// SPDX-License-Identifier: GPL-3.0-only

#include <QBuffer>
#include <QTest>
#include <QtEndian>

#include "qmlui/jobs/TaskCenter.h"
#include "qmlui/servers/ServerListModel.h"
#include "qmlui/tools/ZipPeek.h"
#include "tasks/Task.h"

namespace {

void appendLe16(QByteArray& out, quint16 v)
{
    char buf[2];
    qToLittleEndian(v, buf);
    out.append(buf, 2);
}

void appendLe32(QByteArray& out, quint32 v)
{
    char buf[4];
    qToLittleEndian(v, buf);
    out.append(buf, 4);
}

void appendLe64(QByteArray& out, quint64 v)
{
    char buf[8];
    qToLittleEndian(v, buf);
    out.append(buf, 8);
}

QByteArray buildStoredZip(const QByteArray& name, const QByteArray& payload)
{
    QByteArray out;
    // Local file header (30 bytes + name)
    appendLe32(out, 0x04034b50);
    appendLe16(out, 20);
    appendLe16(out, 0);
    appendLe16(out, 0);  // method = stored
    appendLe16(out, 0);
    appendLe16(out, 0);
    appendLe32(out, 0);
    appendLe32(out, static_cast<quint32>(payload.size()));
    appendLe32(out, static_cast<quint32>(payload.size()));
    appendLe16(out, static_cast<quint16>(name.size()));
    appendLe16(out, 0);
    out.append(name);
    out.append(payload);

    const quint32 cdOffset = static_cast<quint32>(out.size());
    // Central directory header (46 bytes + name)
    appendLe32(out, 0x02014b50);
    appendLe16(out, 20);
    appendLe16(out, 20);
    appendLe16(out, 0);
    appendLe16(out, 0);
    appendLe16(out, 0);
    appendLe16(out, 0);
    appendLe32(out, 0);
    appendLe32(out, static_cast<quint32>(payload.size()));
    appendLe32(out, static_cast<quint32>(payload.size()));
    appendLe16(out, static_cast<quint16>(name.size()));
    appendLe16(out, 0);
    appendLe16(out, 0);
    appendLe16(out, 0);
    appendLe16(out, 0);
    appendLe32(out, 0);
    appendLe32(out, 0);  // local header offset = 0
    out.append(name);
    const quint32 cdSize = static_cast<quint32>(out.size()) - cdOffset;

    // EOCD (22 bytes)
    appendLe32(out, 0x06054b50);
    appendLe16(out, 0);
    appendLe16(out, 0);
    appendLe16(out, 1);
    appendLe16(out, 1);
    appendLe32(out, cdSize);
    appendLe32(out, cdOffset);
    appendLe16(out, 0);
    return out;
}

class DummyTask : public Task {
    Q_OBJECT
   public:
    bool finishImmediately = false;
    void finishNow() { emitSucceeded(); }

   protected:
    void executeTask() override
    {
        if (finishImmediately) {
            emitSucceeded();
        }
    }
};

}  // namespace

class QmlUiHelpersTest : public QObject {
    Q_OBJECT

   private slots:
    void zipPeekReadsStoredEntryAndEnforcesBounds()
    {
        const QByteArray zipBytes = buildStoredZip("hello.txt", "hello ffprism");
        QBuffer buf;
        buf.setData(zipBytes);
        QVERIFY(buf.open(QIODevice::ReadOnly));

        ZipPeek peek;
        QVERIFY(peek.open(&buf));
        QVERIFY(peek.contains("hello.txt"));
        QVERIFY(!peek.contains("missing.txt"));
        QCOMPARE(peek.read("hello.txt"), QByteArray("hello ffprism"));
        QCOMPARE(peek.read("missing.txt"), QByteArray());
        // maxSize smaller than entry rejects reading oversized payloads cleanly
        QCOMPARE(peek.read("hello.txt", 4), QByteArray());
    }

    void zipPeekRejectsZip64Overflow()
    {
        // Craft a Zip64 EOCD (56 bytes) + Zip64 Locator (20 bytes) + classic EOCD (22 bytes)
        QByteArray bad;
        // Zip64 EOCD at offset 0
        appendLe32(bad, 0x06064b50);
        appendLe64(bad, 44);
        appendLe16(bad, 45);
        appendLe16(bad, 45);
        appendLe32(bad, 0);
        appendLe32(bad, 0);
        appendLe64(bad, 1);
        appendLe64(bad, 1);
        appendLe64(bad, 0x20000ULL);               // cdSize
        appendLe64(bad, 0xFFFFFFFFFFFF8000ULL);    // cdOffset that wraps quint64 when added to cdSize

        // Zip64 locator at offset 56
        appendLe32(bad, 0x07064b50);
        appendLe32(bad, 0);
        appendLe64(bad, 0);
        appendLe32(bad, 1);

        // Classic EOCD pointing to zip64
        appendLe32(bad, 0x06054b50);
        appendLe16(bad, 0);
        appendLe16(bad, 0);
        appendLe16(bad, 0xFFFF);
        appendLe16(bad, 0xFFFF);
        appendLe32(bad, 0xFFFFFFFF);
        appendLe32(bad, 0xFFFFFFFF);
        appendLe16(bad, 0);

        QBuffer buf(&bad);
        QVERIFY(buf.open(QIODevice::ReadOnly));
        ZipPeek peek;
        QVERIFY(!peek.open(&buf));
    }

    void taskCenterSkipsFinishedTasks()
    {
        auto* tc = TaskCenter::instance();
        QCOMPARE(tc->count(), 0);

        tc->track(nullptr, "null task", "test");
        QCOMPARE(tc->count(), 0);

        auto doneTask = makeShared<DummyTask>();
        doneTask->finishImmediately = true;
        doneTask->start();
        QVERIFY(doneTask->isFinished());

        tc->track(doneTask, "already done", "test");
        QCOMPARE(tc->count(), 0);
        QVERIFY(!tc->busy());

        auto liveTask = makeShared<DummyTask>();
        liveTask->start();
        QVERIFY(!liveTask->isFinished());

        tc->track(liveTask, "working", "test");
        QCOMPARE(tc->count(), 1);
        QVERIFY(tc->busy());
        QCOMPARE(tc->title(), QStringLiteral("working"));

        liveTask->finishNow();
        QCOMPARE(tc->count(), 0);
        QVERIFY(!tc->busy());
    }

    void serverListModelAddressValidationAndSafeRemove()
    {
        ServerListModel model;
        QCOMPARE(model.count(), 0);
        QVERIFY(!model.pinging());

        QVERIFY(!model.addressProblem("").isEmpty());
        QVERIFY(!model.addressProblem("invalid host").isEmpty());
        QVERIFY(model.addressProblem("play.example.com").isEmpty());
        QVERIFY(model.addressProblem("play.example.com:25565").isEmpty());

        model.remove(-1);
        model.remove(0);
        QCOMPARE(model.count(), 0);
        QVERIFY(!model.pinging());
    }
};

QTEST_GUILESS_MAIN(QmlUiHelpersTest)
#include "QmlUiHelpers_test.moc"

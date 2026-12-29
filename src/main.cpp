#include <QJsonDocument>
#include <QSettings>
#include <QIcon>
#include <QPixmap>
#include "Campus.h"
#include <QProcess>
#include <QTimer>
#include <QFileInfo>
#include "Journal.h"
#include <QDir>
#include <QStandardPaths>
#include <QLockFile>
#include <QDebug>
#include "ParkingSystem.h"
#include "Car.h"
#include "Motorcycle.h"
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QVariant>
#include "QrCode.inc"
#include <QPainter>
#include <QPdfWriter>
#include <QBuffer>
#include <QSaveFile>
#include <QDateTime>
#include <QDesktopServices>

static QImage ticketCode(const ParkingTicket& t) {
    using qrcodegen::QrCode;
    auto code=QrCode::encodeText(t.id().c_str(),QrCode::Ecc::MEDIUM);
    int side=(code.getSize()+8)*12;
    QImage image(side,side,QImage::Format_RGB32);
    image.fill(Qt::white);
    QPainter p(&image);
    for(int y=0;y<code.getSize();++y)
        for(int x=0;x<code.getSize();++x)
            if(code.getModule(x,y)) p.fillRect((x+4)*12,(y+4)*12,12,12,Qt::black);
    p.end();
    return image;
}

static void writePdf(QIODevice& out,const ParkingTicket& t,const Vehicle& v,const QImage& qr,QString method) {
    QPdfWriter pdf(&out);
    pdf.setResolution(144);
    pdf.setPageSize(QPageSize(QPageSize::A5));
    pdf.setPageMargins(QMarginsF(10,10,10,10));
    QPainter p(&pdf);
    if(!p.isActive()) throw std::runtime_error("PDF unavailable");
    const int w=pdf.width();
    auto text=[&](int y,QString value,int size,QString color,bool bold=false,int x=0){
        QFont f("Arial"); f.setPixelSize(size); f.setBold(bold);
        p.setFont(f); p.setPen(QColor(color));
        p.drawText(QRect(x,y,w-x,50),Qt::AlignVCenter|Qt::AlignLeft,
                   p.fontMetrics().elidedText(value,Qt::ElideRight,w-x));
    };
    QString navy="#122849",blue="#2358d1",gray="#50647f";
    p.fillRect(0,0,w,90,QColor(navy));
    text(20,"CampusPark    /    University parking",26,"white",true,24);
    text(118,t.active()?"Parking ticket":"Payment receipt",40,navy,true);
    text(172,t.active()?"ACTIVE    /    Payment pending":QString("PAID    /    Demo / ")+method,22,blue,true);
    int y=244;
    auto row=[&](QString label,QString value){
        p.fillRect(0,y,w,1,QColor("#d6deea"));
        text(y+2,label,21,gray);
        text(y+2,value,22,navy,true,210);
        y+=57;
    };
    row("Ticket",QString::fromStdString(t.id()));
    row("Vehicle",QString::fromStdString(t.plate()+"  /  "+std::string(v.getVehicleType())));
    row("Parking bay",QString::fromStdString(t.space()));
    row("Entry",QString::number(t.entry())+":00");
    row("Base rate",QString("RM %1").arg(v.calculateFee(1),0,'f',2));
    if(!t.active()){
        row("Exit",QString::number(t.exitTime())+":00");
        row("Duration",QString::number(t.exitTime()-t.entry())+" h");
        row("Total paid",QString("RM %1").arg(t.fee(),0,'f',2));
    }
    p.drawImage(QRect(0,736,232,232),qr);
    text(798,"Scan for ticket ID",24,navy,true,252);
    text(844,QString::fromStdString(t.id()),24,blue,true,252);
    text(994,"Exported "+QDateTime::currentDateTime().toString("yyyy-MM-dd HH:mm")+"   /   Local time",18,gray);
    if(!p.end()) throw std::runtime_error("PDF write failed");
}

class Desk : public QObject {
    Q_OBJECT
    Journal journal;
    Campus campus;
    ParkingSystem& system_ = journal.state;
public:
    int discount=0;
    // Ticket numbers follow the permanent sequence of successful park events.
    struct Dates {
        QMap<QString,QString> parked,paid;
        Dates() {
            QSqlQuery q;
            if(!q.exec("SELECT op,a,datetime(created,'localtime') FROM events WHERE op IN ('park','pay') ORDER BY seq"))
                return;
            int next=0;
            while(q.next()){
                auto date=q.value(2).toString();
                if(q.value(0).toString()=="park")
                    parked[QString("T%1").arg(++next,3,10,QChar('0'))]=date;
                else paid[q.value(1).toString()]=date;
            }
        }
    };
    Q_INVOKABLE QString exportSelection(QStringList selected) const {
        if(selected.isEmpty())return "No matching records";
        Dates times;
        if(campus.user.isEmpty()) return "Sign in first";
        auto dir=QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation);
        if(dir.isEmpty() || !QDir(dir).mkpath("CampusPark")) return "Documents folder unavailable";
        QString path=dir+"/CampusPark/CampusPark-transactions-"+QDateTime::currentDateTime().toString("yyyyMMdd-hhmmss-zzz")+".csv";
        QSaveFile file(path);
        if(!file.open(QIODevice::WriteOnly)) return "Could not open export file";
        QByteArray csv="Ticket,Bay,Entry_hour,Exit_hour,Status,Paid_RM,Method_and_discount,Recorded_in_local,Recorded_paid_local\r\n";
        for(const QString& id:selected){
            auto key=id.toStdString();
            if(!system_.history().contains(key))return "Ticket unavailable";
            const auto& t=system_.history().at(key);
            QString method=methods.value(id);
            if(method.startsWith("Touch 'n Go")) method.replace("Touch 'n Go","TNG");
            csv+=(QStringList{id,QString::fromStdString(t.space()),QString::number(t.entry()),
                    t.active()?QString():QString::number(t.exitTime()),t.active()?"Active":"Paid",
                    QString::number(t.fee(),'f',2),method,times.parked.value(id),times.paid.value(id)}.join(",")+"\r\n").toUtf8();
        }
        if(file.write(csv)!=csv.size() || !file.commit()) return "Export failed";
        return "Saved "+QDir::toNativeSeparators(path);
    }
    Q_INVOKABLE bool nightMode() const {
        return QSettings().value("appearance/night",false).toBool();
    }
    Q_INVOKABLE void rememberNight(bool value) {
        QSettings().setValue("appearance/night",value);
    }
    Q_INVOKABLE bool publishBoard(const QVariantList &bays) {
        if(campus.user.isEmpty() || bays.size()!=24) return false;
        QVariantList states;
        for(const auto &item:bays){
            const auto b=item.toMap();
            states << (!b.value("held").toString().isEmpty()?2:b.value("free").toBool()?0:1);
        }
        QSaveFile file("campus-board.json");
        auto bytes=QJsonDocument::fromVariant(states).toJson(QJsonDocument::Compact);
        return file.open(QIODevice::WriteOnly) && file.write(bytes)==bytes.size() && file.commit();
    }
    Q_INVOKABLE QString backupDatabase() {
        if(campus.user.isEmpty() || !campus.admin) return "Administrator access required";
        auto dir=QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation);
        if(dir.isEmpty() || !QDir(dir).mkpath("CampusPark")) return "Documents folder unavailable";
        auto path=dir+"/CampusPark/Backup-"+QDateTime::currentDateTime().toString("yyyyMMdd-hhmmss-zzz")+".sqlite";
        QSqlQuery q;
        if(!q.prepare("VACUUM INTO ?")) return q.lastError().text();
        q.addBindValue(path);
        if(!q.exec()) return q.lastError().text();
        return "Saved "+QDir::toNativeSeparators(path);
    }
    Q_INVOKABLE bool initial() const {return campus.first();}
    Q_INVOKABLE void logout(){campus.user.clear();campus.admin=false;discount=0;}
    Q_INVOKABLE QVariantMap login(QString name,QString pass,bool create){
        try{
            campus.authenticate(name,pass,create);
            return {{"ok",true},{"admin",campus.admin},{"user",campus.user}};
        }catch(const std::exception& e){return {{"ok",false},{"message",QString::fromUtf8(e.what())}};}
    }
    Q_INVOKABLE void setDiscount(int index){
        discount=index==1?20:index==2?10:0;
    }
    QMap<QString,QString> methods;
    Q_SIGNAL void scanned(QString kind,QString result,QString error);
    Q_INVOKABLE void scan(QString kind,QUrl file) {
        QDir root(QCoreApplication::applicationDirPath());
        root.cdUp();
#ifdef Q_OS_WIN
        auto python=root.filePath(".scan-env/Scripts/python.exe");
#else
        auto python=root.filePath(".scan-env/bin/python");
#endif
        auto script=root.filePath("scanner.py");
        if(!QFileInfo::exists(python)||!QFileInfo::exists(script)){
            emit scanned(kind,"","Install the optional scanner in the project folder first.");
            return;
        }
        auto proc=new QProcess(this);
        connect(proc,&QProcess::errorOccurred,this,[this,proc,kind](QProcess::ProcessError error){
            if(error==QProcess::FailedToStart){
                emit scanned(kind,"","Cannot start scanner. Check the Python installation.");
                proc->deleteLater();
            }
        });
        connect(proc,&QProcess::finished,this,[this,proc,kind](int code,QProcess::ExitStatus status){
            auto output=QString::fromUtf8(proc->readAllStandardOutput()).trimmed().section('\n',-1).trimmed();
            if(code || status!=QProcess::NormalExit)
                emit scanned(kind,"","Scan failed. Check the image and scanner installation.");
            else if(output.isEmpty())
                emit scanned(kind,"","No clear match. Try a closer crop or enter manually.");
            else emit scanned(kind,output,"");
            proc->deleteLater();
        });
        QTimer::singleShot(45000,proc,[proc]{if(proc->state()!=QProcess::NotRunning)proc->kill();});
        proc->start(python,QStringList{script,kind,file.toLocalFile()});
    }
    explicit Desk(QString path): journal(path) {
        // The existing journal has a spare text field for payment events.
        QSqlQuery q;
        if(!q.exec("SELECT a,b FROM events WHERE op='pay'"))
            throw std::runtime_error(q.lastError().text().toStdString());
        while(q.next()) {
            auto label=q.value(1).toString().replace("|20"," / Student 20%").replace("|10"," / Staff 10%");
            methods[q.value(0).toString()]=label.isEmpty()?QString("Unspecified"):label;
        }
    }
    Q_INVOKABLE QVariantMap recommend(QString input) const {
        try {
            if(campus.user.isEmpty()) throw std::logic_error("Sign in first");
            const Vehicle& vehicle=system_.viewVehicle(input.trimmed().toStdString());
            for(auto& [id,t]:system_.history())
                if(t.active() && t.plate()==vehicle.getRegistrationNumber())
                    return {{"ok",false},{"message","Already parked in "+QString::fromStdString(t.space())}};
            auto holds=campus.holds();
            auto held=holds.key(QString::fromStdString(vehicle.getRegistrationNumber()));
            if(!held.isEmpty())return {{"ok",true},{"bay",held},{"message","Reserved for you / "+held}};
            const std::string order=vehicle.getVehicleType()=="Motorcycle"?"CBA":"ABC";
            for(char zone:order)
                for(auto& [id,spot]:system_.viewParkingSpaces())
                    if(id.front()==zone && spot.isAvailable() && !holds.contains(QString::fromStdString(id)))
                        return {{"ok",true},{"bay",QString::fromStdString(id)},
                            {"message",QString::fromStdString(std::string(vehicle.getVehicleType())+" / Recommended "+id)}};
            return {{"ok",false},{"message","All spaces occupied"}};
        } catch(const std::exception& e) {
            return {{"ok",false},{"message",QString::fromUtf8(e.what())}};
        }
    }
    Q_INVOKABLE QVariantMap settle(QString raw,int hour,QString method,int tender,bool approved) {
        try {
            if(campus.user.isEmpty()) throw std::logic_error("Sign in first");
            auto ticket=raw.trimmed().toUpper();
            auto id=ticket.toStdString();
            auto base=system_.calculateParkingFee(id,hour);
            auto fee=base*(100-discount)/100;
            if(!QStringList{"Cash","Card","Touch 'n Go","DuitNow"}.contains(method))
                throw std::invalid_argument("Select a payment method");
            if(!approved) return {{"ok",false},{"message","Declined. Ticket remains active."}};
            if(method=="Cash" && tender<fee)
                throw std::invalid_argument("Insufficient cash. Ticket remains active.");
            journal.save("pay",ticket,discount?method+"|"+QString::number(discount):method,hour);
            if(discount) method+=discount==20?" / Student 20%":" / Staff 10%";
            methods[ticket]=method;
            QString msg=QString("%1 / Paid RM%2 / Space released").arg(method).arg(fee,0,'f',2);
            if(method=="Cash") msg+=QString(" / Change RM%1").arg(tender-fee,0,'f',2);
            return {{"ok",true},{"message",msg}};
        } catch(const std::exception& e) {
            return {{"ok",false},{"message",QString::fromUtf8(e.what())}};
        }
    }
    Q_INVOKABLE QVariantMap document(QString raw,QString format) {
        try {
            if(campus.user.isEmpty()) throw std::logic_error("Sign in first");
            auto& t=system_.viewTicket(raw.trimmed().toUpper().toStdString());
            auto qr=ticketCode(t);
            auto id=QString::fromStdString(t.id());
            if(format=="preview") {
                QByteArray bytes;
                QBuffer buffer(&bytes);
                buffer.open(QIODevice::WriteOnly);
                if(!qr.save(&buffer,"PNG")) throw std::runtime_error("PNG unavailable");
                return {{"ok",true},{"code","data:image/png;base64,"+QString::fromLatin1(bytes.toBase64())},
                        {"method",methods.value(id)},{"id",id},{"active",t.active()},{"bay",QString::fromStdString(t.space())},
                        {"plate",QString::fromStdString(t.plate())}};
            }
            QString dir=QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation);
            if(dir.isEmpty() || !QDir(dir).mkpath("CampusPark")) throw std::runtime_error("Documents folder unavailable");
            dir+="/CampusPark";
            bool png=format=="png";
            QString path=dir+"/CampusPark-"+id+(png?"-QR.png":t.active()?"-Ticket.pdf":"-Receipt.pdf");
            QSaveFile out(path);
            if(!out.open(QIODevice::WriteOnly)) throw std::runtime_error("Cannot open export file");
            if(png){
                if(!qr.save(&out,"PNG")) throw std::runtime_error("PNG write failed");
            } else writePdf(out,t,system_.viewVehicle(t.plate()),qr,methods.value(id));
            if(!out.commit()) throw std::runtime_error("Close the previous file and retry");
            return {{"ok",true},{"message","Saved "+QDir::toNativeSeparators(path)}};
        } catch(const std::exception& e) {
            return {{"ok",false},{"message",QString::fromUtf8(e.what())}};
        }
    }
    Q_INVOKABLE bool openExports() {
        return QDesktopServices::openUrl(QUrl::fromLocalFile(
            QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation)+"/CampusPark"));
    }
    Q_INVOKABLE QVariantMap snapshot() const {
        if(campus.user.isEmpty()) return {};
        auto s = journal.session();
        auto holds=campus.holds();
        Dates times;
        QVariantList bays, records, drivers;
        QMap<QString,qint64> expires;
        QSqlQuery deadlines;
        if(deadlines.exec("SELECT bay,expires FROM holds"))
            while(deadlines.next())
                expires[deadlines.value(0).toString()]=deadlines.value(1).toLongLong();
        QMap<QString,QString> active,types;
        for(auto& [id,t]:system_.history()) {
            auto ticket=QString::fromStdString(id);
            auto space=QString::fromStdString(t.space());
            if(t.active()) {
                active[space]=ticket;
                types[space]=QString::fromStdString(std::string(system_.viewVehicle(t.plate()).getVehicleType()));
            }
            records << QVariantMap{{"day",times.parked.value(ticket).left(10)},
                {"paidDay",times.paid.value(ticket).left(10)},{"method",methods.value(ticket)},{"id",ticket},{"plate",QString::fromStdString(t.plate())},
                {"space",space},{"start",t.entry()},{"end",t.exitTime()},{"fee",t.fee()},{"active",t.active()}};
        }
        for(auto& [plate,v]:system_.registry())
            drivers << QVariantMap{{"plate",QString::fromStdString(plate)},{"owner",QString::fromStdString(v->getOwnerName())},
                {"kind",QString::fromStdString(std::string(v->getVehicleType()))}};
        for(auto& [id,spot]:system_.viewParkingSpaces()) {
            auto name=QString::fromStdString(id);
            bays << QVariantMap{{"expires",expires.value(name)},{"held",holds.value(name)},{"type",types.value(name)},{"name",name},{"free",spot.isAvailable()},{"ticket",active.value(name)}};
        }
        return {{"records",records},{"drivers",drivers},{"total",system_.displaySummary().revenue},
                {"bays",bays},{"reserved",int(holds.size())},{"available",int(s.available)-int(holds.size())},{"occupied",int(s.occupied)},
                {"registered",int(s.registered)},{"completed",int(s.completed)},{"revenue",s.revenue}};
    }
    Q_INVOKABLE QVariantMap run(QString action, QString plate, QString owner, int kind,
                                QString bay, int hour, QString ticket) {
        QString msg, issued;
        try {
            if(campus.user.isEmpty()) throw std::logic_error("Sign in first");
            auto key = plate.trimmed().toStdString();
            auto id = ticket.trimmed().toUpper().toStdString();
            if (action=="register") {
                journal.save(action,plate.trimmed(),owner.trimmed(),kind);
                msg="Vehicle registered";
            } else if (action=="vehicle") {
                auto& v=system_.viewVehicle(key);
                msg=QString::fromStdString(std::string(v.getVehicleType())+" / "+v.getRegistrationNumber()+" / "+v.getOwnerName());
            } else if(action=="reserve" || action=="release" || action=="park") {
                const auto& canonical=system_.viewVehicle(key).getRegistrationNumber();
                auto normalized=QString::fromStdString(canonical);
                auto holds=campus.holds();
                if(!system_.viewParkingSpaces().at(bay.toStdString()).isAvailable())
                    throw std::logic_error("Space occupied");
                for(const auto& [num,t]:system_.history())
                    if(t.active() && t.plate()==canonical) throw std::logic_error("Already parked");
                if(action!="park"){
                    campus.reserve(bay,normalized,action=="release");
                    return {{"ok",true},{"message",action=="reserve"?"Reserved "+bay+" for 30 minutes":QString("Reservation cancelled")}};
                }
                if(holds.contains(bay) && holds.value(bay)!=normalized)
                    throw std::logic_error("Reserved for another vehicle");
                if(holds.values().contains(normalized) && holds.key(normalized)!=bay)
                    throw std::logic_error("Use your reserved space or cancel it first");
                journal.save(action,plate.trimmed(),bay,hour);
                for(auto& [num,t]:system_.history()) if(t.active() && t.space()==bay.toStdString())
                issued=QString::fromStdString(t.id());
                msg="Ticket "+issued+" issued for "+bay;
            } else {
                auto& t=system_.viewTicket(id);
                if (action=="ticket") {
                    msg=QString::fromStdString(t.id()+" / "+t.plate()+" / "+t.space())+
                        " / In "+QString::number(t.entry())+
                        (t.active()?QString(" / Active"):QString(" / Out %1 / Paid RM%2").arg(t.exitTime()).arg(t.fee(),0,'f',2));
                } else {
                    auto base=system_.calculateParkingFee(id,hour);
            auto fee=base*(100-discount)/100;
                    if(action=="quote") return {{"ok",true},{"amount",fee},{"base",base},
                        {"message",QString("%1 h / RM%2").arg(t.duration(hour)).arg(fee,0,'f',2)}};
                    if(action=="cancel") msg="Cancelled. Ticket remains active.";
                    else throw std::invalid_argument("Use checkout to pay");
                }
            }
            return {{"ok",true},{"message",msg},{"issued",issued}};
        } catch(const std::exception& e) {
            return {{"ok",false},{"message",QString::fromUtf8(e.what())}};
        }
    }
};
int main(int argc,char** argv) {
    QGuiApplication app(argc,argv);
    app.setApplicationDisplayName("CampusPark");
    QPixmap badge(64,64); badge.fill(Qt::transparent);
    QPainter pen(&badge); pen.setBrush(QColor("#102344")); pen.setPen(Qt::NoPen);
    pen.drawRoundedRect(0,0,64,64,14,14);
    pen.setPen(QColor("#54dfc0")); QFont font("Arial"); font.setPixelSize(46); font.setBold(true);
    pen.setFont(font); pen.drawText(badge.rect(),Qt::AlignCenter,"P"); pen.end();
    app.setWindowIcon(QIcon(badge));
    QQuickStyle::setStyle("Basic");
    try {
    // Resolve the original storage folder before switching to the new name.
    app.setApplicationName("ParkNexusAI");
    auto dir=QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
    app.setApplicationName("CampusPark");
    app.setOrganizationName("CampusPark");
    if(!QDir().mkpath(dir)) throw std::runtime_error("Cannot create data directory");
    QLockFile lock(dir+"/parking.lock");
    if(!lock.tryLock()) throw std::runtime_error("Database busy. Close the other window.");
    Desk desk(dir+"/campus-v2.sqlite");
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("desk",&desk);
    engine.load(QUrl("qrc:/qml/Main.qml"));
    if(engine.rootObjects().isEmpty()) return 1;
    return app.exec();
    } catch(const std::exception& e) { qCritical()<<e.what(); return 2; }
}
#include "main.moc"

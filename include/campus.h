#pragma once
#include <QtNetwork/QPasswordDigestor>
#include <QRandomGenerator>
#include <QSqlQuery>
#include <QSqlError>
#include <QDateTime>
#include <QVariant>
#include <QMap>
#include <stdexcept>

class Campus {
    static QSqlQuery query(QString sql, QVariantList values={}) {
        QSqlQuery q;
        if(!q.prepare(sql)) throw std::runtime_error(q.lastError().text().toStdString());
        for(const auto& v:values) q.addBindValue(v);
        if(!q.exec()) throw std::runtime_error(q.lastError().text().toStdString());
        return q;
    }
    static QByteArray digest(QString password,QByteArray salt) {
        auto result=QPasswordDigestor::deriveKeyPbkdf2(QCryptographicHash::Sha256,
                         password.toUtf8(),salt,600000,32);
        if(result.size()!=32) throw std::runtime_error("Password service unavailable");
        return result;
    }
public:
    QString user;
    bool admin=false;
    Campus(){
        query("CREATE TABLE IF NOT EXISTS accounts(name TEXT PRIMARY KEY,salt BLOB,digest BLOB,admin INTEGER)");
        query("CREATE TABLE IF NOT EXISTS holds(bay TEXT PRIMARY KEY,plate TEXT UNIQUE,expires INTEGER)");
    }
    bool first() const { return !query("SELECT 1 FROM accounts LIMIT 1").next(); }
    void authenticate(QString name,QString password,bool create) {
        name=name.trimmed().toLower();
        if(name.size()<3 || name.size()>32 || password.size()<8)
            throw std::invalid_argument("Use 3-32 characters for the name and at least 8 for the password.");
        if(create){
            bool initial=first();
            if(!initial && !admin) throw std::logic_error("Administrator required");
            if(query("SELECT name FROM accounts WHERE name=?",{name}).next())
                throw std::logic_error("Username taken");
            QByteArray salt(16,0);
            for(auto& c:salt) c=char(QRandomGenerator::system()->generate()&255);
            query("INSERT INTO accounts VALUES(?,?,?,?)",{name,salt,digest(password,salt),int(initial)});
            if(!initial) return;
            admin=true;
        } else {
            auto q=query("SELECT salt,digest,admin FROM accounts WHERE name=?",{name});
            if(!q.next() || q.value(1).toByteArray()!=digest(password,q.value(0).toByteArray()))
                throw std::logic_error("Incorrect username or password");
            admin=q.value(2).toBool();
        }
        user=name;
    }
    QMap<QString,QString> holds() const {
        auto q=query("SELECT bay,plate FROM holds WHERE expires>?",{QDateTime::currentSecsSinceEpoch()});
        QMap<QString,QString> result;
        while(q.next()) result.insert(q.value(0).toString(),q.value(1).toString());
        return result;
    }
    void reserve(QString bay,QString plate,bool cancel) {
        auto now=QDateTime::currentSecsSinceEpoch();
        query("DELETE FROM holds WHERE expires<=?",{now});
        auto map=holds();
        if(cancel){
            if(map.value(bay)!=plate) throw std::logic_error("Select this vehicle's reserved bay");
            query("DELETE FROM holds WHERE bay=? AND plate=?",{bay,plate});
        } else {
            if(map.contains(bay)||map.values().contains(plate)) throw std::logic_error("Bay or vehicle already reserved");
            query("INSERT INTO holds VALUES(?,?,?)",{bay,plate,now+1800});
        }
    }
};

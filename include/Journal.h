#pragma once
#include <cmath>
#include "ParkingSystem.h"
#include "Car.h"
#include "Motorcycle.h"
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QSqlError>
#include <QVariant>
#include <stdexcept>

// Store only successful commands. Rebuild a candidate before committing it.
// Replay is intended for a small, single-operator campus demonstration.
class Journal {
    QSqlDatabase db;
    Summary baseline;
    static void require(bool ok, QSqlError error) {
        if (!ok) throw std::runtime_error(error.text().toStdString());
    }
    static void apply(ParkingSystem& p, QString op, QString a, QString b, int n) {
        auto key=a.toStdString(), value=b.toStdString();
        if (op=="register") {
            if (n==0) p.registerVehicle(std::make_unique<Car>(key,value));
            else if(n==1) p.registerVehicle(std::make_unique<Motorcycle>(key,value));
            else throw std::invalid_argument("Invalid category");
        } else if(op=="park") p.parkVehicle(key,value,n);
        else if(op=="pay") p.exitVehicle(key,n,true,b.section('|',1,1).toInt());
        else throw std::invalid_argument("Invalid journal entry");
    }
    ParkingSystem restore() {
        ParkingSystem candidate;
        QSqlQuery q(db);
        if(!q.exec("SELECT op,a,b,n FROM events ORDER BY seq")) require(false,q.lastError());
        while(q.next()) apply(candidate,q.value(0).toString(),q.value(1).toString(),
                              q.value(2).toString(),q.value(3).toInt());
        if(q.lastError().isValid()) require(false,q.lastError());
        return candidate;
    }
public:
    ParkingSystem state;
    explicit Journal(QString path) : db(QSqlDatabase::addDatabase("QSQLITE")) {
        db.setDatabaseName(path);
        if(!db.open()) require(false,db.lastError());
        QSqlQuery q(db);
        if(!q.exec("CREATE TABLE IF NOT EXISTS events(seq INTEGER PRIMARY KEY, op TEXT NOT NULL,"
                   "a TEXT NOT NULL,b TEXT,n INTEGER NOT NULL,created TEXT DEFAULT CURRENT_TIMESTAMP)"))
            require(false,q.lastError());
        state=restore();
        baseline=state.displaySummary();
    }
    Summary session() const {
        auto s=state.displaySummary();
        s.revenue=std::round((s.revenue-baseline.revenue)*100)/100;
        s.completed-=baseline.completed;
        return s;
    }
    void save(QString op,QString a,QString b,int n) {
        if(!db.transaction()) require(false,db.lastError());
        try {
            auto candidate=restore();
            apply(candidate,op,a,b,n);
            if(op=="park"){
                QSqlQuery consume(db);
                consume.prepare("DELETE FROM holds WHERE bay=?");
                consume.addBindValue(b);
                if(!consume.exec()) require(false,consume.lastError());
            }
            QSqlQuery q(db);
            if(!q.prepare("INSERT INTO events(op,a,b,n) VALUES(?,?,?,?)")) require(false,q.lastError());
            q.addBindValue(op); q.addBindValue(a); q.addBindValue(b); q.addBindValue(n);
            if(!q.exec()) require(false,q.lastError());
            if(!db.commit()) require(false,db.lastError());
            state=std::move(candidate);
        } catch(...) {
            db.rollback();
            throw;
        }
    }
};

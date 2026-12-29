#include "ParkingSystem.h"
#include "Car.h"
#include "Motorcycle.h"
#include <iostream>
#include <stdexcept>

void check(bool ok) {
    if (!ok) throw std::runtime_error("Unexpected parking state");
}
int main() {
    ParkingSystem p;
    p.registerVehicle(std::make_unique<Car>("ABC1", "Ali"));
    p.registerVehicle(std::make_unique<Motorcycle>("XYZ2", "Mei"));
    auto reject = [&](auto action) {
        auto before = p.displaySummary();
        try { action(); }
        catch (const std::logic_error&) {
            check(before == p.displaySummary());
            return;
        }
        throw std::runtime_error("Invalid operation accepted");
    };
    reject([&]{ p.registerVehicle(std::make_unique<Car>(" abc1 ", "Ali")); });
    reject([&]{ p.parkVehicle("BAD","A01",9); });
    reject([&]{ p.parkVehicle("ABC1","A01",-1); });
    const auto& t = p.parkVehicle("abc1","A01",9);
    check(t.id()=="T001");
    reject([&]{ p.parkVehicle("XYZ2","A01",10); });
    reject([&]{ p.parkVehicle("ABC1","A02",10); });
    reject([&]{ p.exitVehicle("BAD",12,true); });
    reject([&]{ p.exitVehicle(t.id(),9,true); });
    check(p.calculateParkingFee(t.id(),12)==9);
    check(!p.exitVehicle(t.id(),12,false));
    check(t.active() && t.fee()==0 && !p.viewParkingSpaces().at("A01").isAvailable());
    check(p.displaySummary()==Summary{2,23,1,0,0});
    std::cout << "Cancelled payment: A01 occupied, ticket active, RM0 revenue\n";
    check(p.exitVehicle(t.id(),12,true));
    check(!t.active() && t.fee()==9);
    const auto& bike = p.parkVehicle("XYZ2","A01",22);
    reject([&]{ p.exitVehicle(t.id(),13,true); });
    check(bike.active() && !p.viewParkingSpaces().at("A01").isAvailable());
    check(p.exitVehicle(bike.id(),24,true));
    check(p.displaySummary()==Summary{2,24,0,2,11});
    std::cout << "2 completed tickets, 24 available spaces, RM11 revenue\nAll parking checks passed\n";
}

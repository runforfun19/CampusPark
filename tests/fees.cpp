#include "Car.h"
#include "Motorcycle.h"
#include <iostream>
#include <iomanip>
#include <stdexcept>

void checkFee(const Vehicle& vehicle, int hours, double expected) {
    const double actual = vehicle.calculateFee(hours);
    if (actual != expected) throw std::runtime_error("Incorrect fee");
    std::cout << vehicle.getVehicleType() << " | " << hours << " h | RM"
              << std::fixed << std::setprecision(2) << actual << '\n';
}

template<class Action>
void expectInvalid(Action action) {
    try { action(); }
    catch (const std::invalid_argument&) { return; }
    throw std::runtime_error("Invalid input was accepted");
}

int main() {
    Car car(" vab1234 ", " Ali ");
    Motorcycle bike("ABC123", "Mei");
    if (car.getRegistrationNumber() != "VAB1234" || car.getOwnerName() != "Ali")
        throw std::runtime_error("Registration cleanup failed");
    car.displayVehicleInfo();
    bike.displayVehicleInfo();
    checkFee(car, 1, 3);
    checkFee(car, 5, 15);
    checkFee(bike, 1, 1);
    checkFee(bike, 5, 5);
    expectInvalid([&] { car.calculateFee(0); });
    expectInvalid([&] { bike.calculateFee(-1); });
    expectInvalid([] { Car invalid("  ", "Ali"); });
    expectInvalid([] { Motorcycle invalid("ABC123", ""); });
    std::cout << "All vehicle checks passed\n";
}

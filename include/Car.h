#pragma once
#include "Vehicle.h"

class Car : public Vehicle {
public:
    using Vehicle::Vehicle;
    std::string_view getVehicleType() const override { return "Car"; }
    double calculateFee(int hours) const override;
};

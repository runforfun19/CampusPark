#pragma once

#include "Vehicle.h"

class Motorcycle : public Vehicle {
public:
    using Vehicle::Vehicle;

    std::string_view getVehicleType() const override {
        return "Motorcycle";
    }

    double calculateFee(int hours) const override;
};
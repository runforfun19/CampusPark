#pragma once
#include <string>
#include <string_view>

class Vehicle {
    std::string registrationNumber;
    std::string ownerName;

protected:
    static void validateHours(int hours);

public:
    Vehicle(std::string plate, std::string owner);
    virtual ~Vehicle() = default;
    const std::string& getRegistrationNumber() const { return registrationNumber; }
    const std::string& getOwnerName() const { return ownerName; }
    virtual std::string_view getVehicleType() const = 0;
    virtual double calculateFee(int hours) const = 0;
    void displayVehicleInfo() const;
};

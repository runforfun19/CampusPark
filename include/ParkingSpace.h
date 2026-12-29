#pragma once
#include <string>

class ParkingSpace {
    std::string spaceID;
    bool occupied = false;
public:
    explicit ParkingSpace(std::string id);
    const std::string& id() const { return spaceID; }
    bool isAvailable() const { return !occupied; }
    void occupySpace();
    void releaseSpace();
    void displaySpaceInfo() const;
};

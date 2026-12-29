#include "Car.h"

double Car::calculateFee(int hours) const {
    validateHours(hours);
    return 3.0 * hours;
}

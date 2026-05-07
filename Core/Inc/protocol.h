#ifndef PROTOCOL_H
#define PROTOCOL_H

#include <stdint.h>

/**
 * @brief Drone Communication Protocol
 * 
 * Commands are sent as strings or binary packets.
 * Format: [START_BYTE][COMMAND_ID][PAYLOAD_LENGTH][PAYLOAD][CHECKSUM]
 */

#define PROTOCOL_START_BYTE 0xAA

typedef enum {
    CMD_CONNECT = 0x01,
    CMD_ARM     = 0x02,
    CMD_DISARM  = 0x03,
    CMD_LAND    = 0x04,
    CMD_TAKEOFF = 0x05,
    CMD_JOYSTICK = 0x06,
    CMD_STATUS  = 0x07
} CommandID_t;

typedef struct {
    int16_t roll;     // -1000 to 1000
    int16_t pitch;    // -1000 to 1000
    int16_t yaw;      // -1000 to 1000
    int16_t throttle; // 0 to 1000
} JoystickData_t;

#endif // PROTOCOL_H

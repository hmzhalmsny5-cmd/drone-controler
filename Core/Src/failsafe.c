#include "stm32f4xx_hal.h"
#include "telemetry.h"


#define FAILSAFE_TIMEOUT_MS 2000
static uint32_t last_packet_time = 0;

/**
 * @brief Check if failsafe conditions are met
 */
void Failsafe_Check(void) {
  if (HAL_GetTick() - last_packet_time > FAILSAFE_TIMEOUT_MS) {
    if (g_telemetry.is_armed) {
      // Emerency action: Disarm or Land
      g_telemetry.is_armed = 0;
      // Additional logic for landing could be added here
    }
  }
}

/**
 * @brief Reset failsafe timer on valid packet received
 */
void Failsafe_NotifyPacketReceived(void) { last_packet_time = HAL_GetTick(); }

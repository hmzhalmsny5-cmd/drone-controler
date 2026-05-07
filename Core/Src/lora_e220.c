#include "lora_e220.h"

/**
 * @brief Initialize LoRa E220 module
 */
// هذي الدالة مسؤولة عن تهيئة الـ LoRa E220 module
HAL_StatusTypeDef LoRa_E220_Init(LoRa_E220_t *dev) {
  if (dev == NULL || dev->huart == NULL)
    return HAL_ERROR;

  // Set initial mode to Normal (M0=0, M1=0)
  LoRa_E220_SetMode(dev, LORA_MODE_NORMAL);

  // Wait for AUX to be high (module ready)
  while (HAL_GPIO_ReadPin(dev->AUX_Port, dev->AUX_Pin) == GPIO_PIN_RESET)
    ;

  return HAL_OK;
}

/**
 * @brief Set LoRa E220 Operational Mode
 */
void LoRa_E220_SetMode(LoRa_E220_t *dev, uint8_t mode) {
  switch (mode) {
  case LORA_MODE_NORMAL:
    HAL_GPIO_WritePin(dev->M0_Port, dev->M0_Pin, GPIO_PIN_RESET);
    HAL_GPIO_WritePin(dev->M1_Port, dev->M1_Pin, GPIO_PIN_RESET);
    break;
  case LORA_MODE_WOR:
    HAL_GPIO_WritePin(dev->M0_Port, dev->M0_Pin, GPIO_PIN_SET);
    HAL_GPIO_WritePin(dev->M1_Port, dev->M1_Pin, GPIO_PIN_RESET);
    break;
  case LORA_MODE_POWER_SAVE:
    HAL_GPIO_WritePin(dev->M0_Port, dev->M0_Pin, GPIO_PIN_RESET);
    HAL_GPIO_WritePin(dev->M1_Port, dev->M1_Pin, GPIO_PIN_SET);
    break;
  case LORA_MODE_SLEEP:
    HAL_GPIO_WritePin(dev->M0_Port, dev->M0_Pin, GPIO_PIN_SET);
    HAL_GPIO_WritePin(dev->M1_Port, dev->M1_Pin, GPIO_PIN_SET);
    break;
  }
  // Small delay for mode switching stability
  HAL_Delay(10);
}

/**
 * @brief Send data via LoRa
 */
HAL_StatusTypeDef LoRa_E220_Send(LoRa_E220_t *dev, uint8_t *data,
                                 uint16_t size) {
  return HAL_UART_Transmit(dev->huart, data, size, 100);
}

/**
 * @brief Receive data via LoRa (Blocking)
 */
HAL_StatusTypeDef LoRa_E220_Receive(LoRa_E220_t *dev, uint8_t *data,
                                    uint16_t size) {
  return HAL_UART_Receive(dev->huart, data, size, 100);
}

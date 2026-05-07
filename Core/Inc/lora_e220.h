#ifndef LORA_E220_H
#define LORA_E220_H

#include "stm32f4xx_hal.h" // Replace with your specific HAL if needed

/**
 * @brief LoRa E220 Driver for STM32
 */

typedef struct {
  UART_HandleTypeDef *huart;
  GPIO_TypeDef *M0_Port;
  uint16_t M0_Pin;
  GPIO_TypeDef *M1_Port;
  uint16_t M1_Pin;
  GPIO_TypeDef *AUX_Port;
  uint16_t AUX_Pin;
} LoRa_E220_t;

/* Function Prototypes */
HAL_StatusTypeDef LoRa_E220_Init(LoRa_E220_t *dev);
HAL_StatusTypeDef LoRa_E220_Send(LoRa_E220_t *dev, uint8_t *data,
                                 uint16_t size);
HAL_StatusTypeDef LoRa_E220_Receive(LoRa_E220_t *dev, uint8_t *data,
                                    uint16_t size);
void LoRa_E220_SetMode(LoRa_E220_t *dev, uint8_t mode);

#define LORA_MODE_NORMAL 0
#define LORA_MODE_WOR 1
#define LORA_MODE_POWER_SAVE 2
#define LORA_MODE_SLEEP 3

#endif // LORA_E220_H

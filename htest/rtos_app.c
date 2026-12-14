#include <stdint.h>
#include <stddef.h>
#include "FreeRTOS.h"
#include "task.h"
#include "queue.h"
#include "semphr.h"

#define UART_TX   (*(volatile uint32_t *)0x10000000UL)
#define SIM_EXIT  (*(volatile uint32_t *)0x10000008UL)

void *memset(void *dst, int c, size_t n) {
    unsigned char *p = (unsigned char *)dst;
    while (n--) *p++ = (unsigned char)c;
    return dst;
}
void *memcpy(void *dst, const void *src, size_t n) {
    unsigned char *d = (unsigned char *)dst;
    const unsigned char *s = (const unsigned char *)src;
    while (n--) *d++ = *s++;
    return dst;
}

static void uart_puts(const char *s) {
    while (*s) UART_TX = (uint32_t)(unsigned char)(*s++);
}

static QueueHandle_t q;
static SemaphoreHandle_t sem;

static void producer_task(void *arg) {
    (void)arg;
    for (uint32_t i = 1; i <= 4; i++) {
        xQueueSend(q, &i, portMAX_DELAY);
        vTaskDelay(1);
    }
    for (;;) vTaskDelay(10);
}

static void consumer_task(void *arg) {
    (void)arg;
    uint32_t sum = 0;
    for (int k = 0; k < 4; k++) {
        uint32_t v = 0;
        xQueueReceive(q, &v, portMAX_DELAY);
        sum += v;
    }
    if (sum == 10 && xSemaphoreGive(sem) == pdTRUE) {
        if (xSemaphoreTake(sem, portMAX_DELAY) == pdTRUE) {
            uart_puts("FREERTOS_CVA6_RTL_PASS sum=10\n");
        }
    }
    SIM_EXIT = 1;
    for (;;) {}
}

int main(void) {
    uart_puts("Booting FreeRTOS on CVA6 RTL...\n");
    q = xQueueCreate(4, sizeof(uint32_t));
    sem = xSemaphoreCreateBinary();
    xTaskCreate(producer_task, "prod", 256, NULL, 2, NULL);
    xTaskCreate(consumer_task, "cons", 256, NULL, 2, NULL);
    vTaskStartScheduler();
    for (;;) {}
    return 0;
}

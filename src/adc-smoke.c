#include <msp430.h>
#include <stdint.h>

#define ADC_BATCH_SIZE 16

static volatile uint16_t adc_completed;

/* Distinct breakpoint addresses for the two LED states. */
__attribute__((noipa))
static void adc_led_on(void)
{
    __no_operation();
}

__attribute__((noipa))
static void adc_led_off(void)
{
    __no_operation();
}

int main(void)
{
    WDTCTL = WDTPW | WDTHOLD;

    /* TI's factory 1 MHz DCO calibration. */
    DCOCTL = 0;
    BCSCTL1 = CALBC1_1MHZ;
    DCOCTL = CALDCO_1MHZ;

    P1OUT = 0;
    P1DIR |= BIT0 | BIT6;

    /* Channel 10 is the internal temperature sensor. With ADC10OSC
       divided by 8, the 64-clock acquisition window exceeds 30 us. */
    ADC10CTL1 = INCH_10 | ADC10DIV_7;
    ADC10CTL0 = SREF_1 | ADC10SHT_3 | REFON | ADC10ON;
    __delay_cycles(10000);

    for (;;) {
        adc_completed = 0;
        while (adc_completed < ADC_BATCH_SIZE) {
            ADC10CTL0 &= ~ADC10IFG;
            ADC10CTL0 |= ENC | ADC10SC;
            while ((ADC10CTL0 & ADC10IFG) == 0) {
                /* Wait for ADC10MEM to be updated. */
            }
            (void)ADC10MEM;
            ++adc_completed;
        }

        P1OUT ^= BIT6;
        if (P1OUT & BIT6) {
            adc_led_on();
        } else {
            adc_led_off();
        }
        __delay_cycles(500000);
    }
}

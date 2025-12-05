/* ***************************************************************************** */
/* You can use this file to define the low-level hardware control fcts for       */
/* LED, button and LCD devices.                                                  */ 
/* Note that these need to be implemented in Assembler.                          */
/* You can use inline Assembler code, or use a stand-alone Assembler file.       */
/* Alternatively, you can implement all fcts directly in master-mind.c,          */  
/* using inline Assembler code there.                                            */
/* The Makefile assumes you define the functions here.                           */
/* ***************************************************************************** */


#ifndef	TRUE
#  define	TRUE	(1==1)
#  define	FALSE	(1==2)
#endif

#define	PAGE_SIZE		(4*1024)
#define	BLOCK_SIZE		(4*1024)

#define	INPUT			 0
#define	OUTPUT			 1

#define	LOW			 0
#define	HIGH			 1


// APP constants   ---------------------------------

// Wiring (see call to lcdInit in main, using BCM numbering)
// NB: this needs to match the wiring as defined in master-mind.c

#define STRB_PIN 24
#define RS_PIN   25
#define DATA0_PIN 23
#define DATA1_PIN 10
#define DATA2_PIN 27
#define DATA3_PIN 22

// -----------------------------------------------------------------------------
// includes 
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <sys/types.h>
#include <time.h>

// -----------------------------------------------------------------------------
// prototypes

int failure (int fatal, const char *message, ...);

// -----------------------------------------------------------------------------
// Functions to implement here (or directly in master-mind.c)

/* this version needs gpio as argument, because it is in a separate file */
void digitalWrite (uint32_t *gpio, int pin, int value) {
  /* ***  COMPLETE the code here, using inline Assembler  ***  */
  if (!gpio){
      fprintf(stderr, "Error: gpio is null in digitalWrite\n");
      return;
  }
  
  if (value == HIGH){
      
      if (pin < 32) {
          asm volatile(
            "STR %[bit], [%[base], #0x1C]\n"            //Store 1 to set registeer
            :
            : [base] "r" (gpio), [bit] "r" (1 << pin)   //Input register
            : "memory"
          );
      }
      else {
          asm volatile(
            "STR %[bit], [%[base], #0x20]\n"              
            :
            : [base] "r" (gpio), [bit] "r" (1 << (pin - 32))    //Adjust pin number for GPSET1
            : "memory"
          );
      }
  }
  else {
      if (pin < 32) {
        asm volatile(
          "STR %[bit], [%[base], #0x28]\n"  // GPCLR0 offset = 0x28
          :
          : [base] "r" (gpio), [bit] "r" (1 << pin)
          : "memory"
        );
    } 
    else {
      asm volatile(
        "STR %[bit], [%[base], #0x2C]\n"  // GPCLR1 offset = 0x2C
        :
        : [base] "r" (gpio), [bit] "r" (1 << (pin - 32))
        : "memory"
      );
    }
  }
  
}
            
            
// adapted from setPinMode
void pinMode(uint32_t *gpio, int pin, int mode /*, int fSel, int shift */) {
  /* ***  COMPLETE the code here, using inline Assembler  ***  */
  uint32_t fsel_reg = (pin / 10) * 4;  // FSEL register offset (each controls 10 pins)
  uint32_t shift = (pin % 10) * 3;      // 3 bits per pin in FSEL
  uint32_t clr_mask = ~(0x7 << shift);     // mask to clear 3 bits
  uint32_t mode_bits = mode << shift;      // mode bits shifted into place

  // clear existing mode bits and set new mode
  asm volatile(
      "LDR R1, [%[base], %[fsel]]\n"      // load current FSEL register
      "AND R1, R1, %[mask]\n"             // clear bits
      "ORR R1, R1, %[mbits]\n"            // set new mode
      "STR R1, [%[base], %[fsel]]\n"     // write updated value back
      :
      : [base] "r" (gpio),  
        [fsel] "r" (fsel_reg),
        [mask] "r" (clr_mask), 
        [mbits] "r" (mode_bits)
      : "r1", "memory"
  );
}

void writeLED(uint32_t *gpio, int led, int value) {
  /* ***  COMPLETE the code here, using inline Assembler  ***  */
  digitalWrite(gpio, led, value); // call the function we just wrote
}

int readButton(uint32_t *gpio, int button) {
  /* ***  COMPLETE the code here, using inline Assembler  ***  */
  uint32_t value;
  // read GPIO level register (GPLEV0 for pins 0-31)
  __asm__ volatile(
      "LDR %[val], [%[base], #0x34]\n"  // GPLEV0 offset = 0x34
      : [val] "=r" (value)              // output to value variable
      : [base] "r" (gpio)               // GPIO base address
      : "memory"
  );
  return (value & (1 << button)) ? LOW : HIGH; // return high if button is 0, low if 1
}

void waitForButton(uint32_t *gpio, int button) {
  /* ***  COMPLETE the code here, just C no Assembler; you can use readButton ***  */
    
    // Button is not pressed (assuming active-low)
    // Small delay to avoid busy waiting at full speed
    while (readButton(gpio, button) == HIGH) {
        for (volatile int i = 0; i < 10000; i++);
    }
    //wait for button release
    while (readButton(gpio, button) == LOW){
        for (volatile int i = 0; i < 10000; i++);
    }
    
    // debounce delay
    for (volatile int i = 0; i < 10000; i++);
}

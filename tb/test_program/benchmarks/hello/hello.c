#include "util.h"
#include <string.h>
#include <stdio.h>
//--------------------------------------------------------------------------
// Main

int main( int argc, char* argv[] )
{
  int d = 0;
  int q = 1;
  for(d = 0; d < 3; d++)
  {
    printf("hello!\n");
    d = q+d;
    printf("trying more on icache\n");
  }
  return 0;
}


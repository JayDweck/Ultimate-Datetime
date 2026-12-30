#include "LocalDatetimeDLL/LocalDatetime.h"
#include <windows.h>
/* 16 threads convert the same times at the same moment, when no segments have been saved yet */
#define T 16
#define N 40000
static volatile LONG go;static uint64_t h[T];
static DWORD WINAPI w(LPVOID a){int t=(int)(size_t)a,i;uint64_t x=0;InterlockedIncrement(&go);while(go<T);for(i=0;i<N;i++){int z=(i*7)%440,y=1900+(i*13)%200;LocalDatetime l=createLocalDatetimeFromUTCDatetime(createUTCDatetime(0,y,(uint8_t)(1+i%12),(uint8_t)(1+i%28),(uint8_t)(i%24),0,0,0,0,99,0,0,1),TimeZones[z][0],2,0,1);x=x*31+l.hour*100u+l.dayOfMonth+l.tzFields+l.ldtInit;}h[t]=x;return 0;}
int main(void){HANDLE a[T];int i,bad=0;for(i=0;i<T;i++)a[i]=CreateThread(0,0,w,(LPVOID)(size_t)i,0,0);WaitForMultipleObjects(T,a,TRUE,INFINITE);for(i=1;i<T;i++)bad+=h[i]!=h[0];printf("threads that disagree: %d of %d  %016llx\n",bad,T,(unsigned long long)h[0]);return bad;}

#include "LocalDatetimeDLL/LocalDatetime.h"
#include <stdint.h>
#ifdef _WIN32
#include <windows.h>
#else
#include <pthread.h>
#endif
/* 16 threads convert the same times at the same moment, when no segments have been saved yet */
#define T 16
#define N 40000
static uint64_t h[T];
#ifdef _WIN32
static volatile LONG go;
#define ready() InterlockedIncrement(&go)
#define started() (go>=T)
#else
static int go;
#define ready() __atomic_add_fetch(&go,1,__ATOMIC_SEQ_CST)
#define started() (__atomic_load_n(&go,__ATOMIC_SEQ_CST)>=T)
#endif
static void work(int t){int i;uint64_t x=0;ready();while(!started());for(i=0;i<N;i++){int z=(i*7)%440,y=1900+(i*13)%200;LocalDatetime l=createLocalDatetimeFromUTCDatetime(createUTCDatetime(0,y,(uint8_t)(1+i%12),(uint8_t)(1+i%28),(uint8_t)(i%24),0,0,0,0,99,0,0,1),TimeZones[z][0],2,0,1);x=x*31+l.hour*100u+l.dayOfMonth+l.tzFields+l.ldtInit;}h[t]=x;}
#ifdef _WIN32
static DWORD WINAPI w(LPVOID a){work((int)(size_t)a);return 0;}
static void runAll(void){HANDLE a[T];int i;for(i=0;i<T;i++)a[i]=CreateThread(0,0,w,(LPVOID)(size_t)i,0,0);WaitForMultipleObjects(T,a,TRUE,INFINITE);}
#else
static void*w(void*a){work((int)(size_t)a);return 0;}
static void runAll(void){pthread_t a[T];int i;for(i=0;i<T;i++)if(pthread_create(&a[i],0,w,(void*)(size_t)i))exit(99);for(i=0;i<T;i++)pthread_join(a[i],0);}
#endif
int main(void){int i,bad=0;runAll();for(i=1;i<T;i++)bad+=h[i]!=h[0];printf("threads that disagree: %d of %d  %016llx\n",bad,T,(unsigned long long)h[0]);return bad;}

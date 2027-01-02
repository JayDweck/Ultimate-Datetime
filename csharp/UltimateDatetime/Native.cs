using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace UltimateDatetime
{
    // The structures of the C libraries, which must match the C headers

    [StructLayout(LayoutKind.Sequential)] internal struct CTicks { public ulong Seconds, Attoseconds; }

    [StructLayout(LayoutKind.Sequential)]
    internal struct CUtc
    {
        public byte Day, Month;
        public int Year;
        public sbyte Gigayear;
        public byte Hour, Minute, Second;
        public sbyte Precision, Uncertainty;
        public byte FutureAdjust;
        public CTicks Tai;
        public ushort Init;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct CLocal
    {
        public byte Day, Month;
        public int Year;
        public sbyte Gigayear;
        public byte Hour, Minute, Second;
        public sbyte Precision, Uncertainty;
        public CTicks Tai;
        public uint Calendar, TzFields;
        public byte SToWMinutes;
        public ushort Init;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct CRel
    {
        public ushort Gigadays;
        public uint Days;
        public byte Hours, Minutes, Seconds;
        public sbyte Precision, Uncertainty;
        public CTicks Ticks;
        public byte Init;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct CDate
    {
        public sbyte Gigayear;
        public int Year;
        public byte Month, Day;
        public uint Calendar;
        public ushort Init;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct CTime
    {
        public byte Hour, Minute, Second;
        public uint Nanosecond, Attosecond;
        public ushort Init;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct CCal { public CDate Date; public CTime Time; public ushort Init; }

    [StructLayout(LayoutKind.Sequential)]
    internal struct CRelCal
    {
        public byte IsNegative, Gigayears;
        public uint Years;
        public byte Months;
        public uint Days;
        public byte Hours, Minutes, Seconds;
        public uint Nanoseconds, Attoseconds;
        public sbyte Precision, Uncertainty;
        public byte Init, EndOfMonth;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal unsafe struct CLocalCal
    {
        public CCal Cc;
        public fixed byte Timezone[33];
        public byte Frame, BOrA, AmbigS, AmbigW, BeforeFlag, FutureAdjust;
        public uint TimezoneIndex;
        public byte PeriodIndex, SToWMinutes;
        public ushort Init;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct COffset { public byte IsNegative, Days, Hours, Minutes, Seconds, Hundredths, Type, Init; }

    [StructLayout(LayoutKind.Sequential)]
    internal struct CUncertain { public double Value, Precision, Uncertainty; }

    [StructLayout(LayoutKind.Sequential)] internal struct CUnix { public long Seconds; public uint Nanosecond, Attosecond; public ushort Init; }
    [StructLayout(LayoutKind.Sequential)] internal struct CJulian { public long Day; public double Fraction; public ushort Init; }
    [StructLayout(LayoutKind.Sequential)] internal struct CGps { public long Week; public uint Second, Nanosecond, Attosecond; public ushort Init; }

    internal static unsafe class Native
    {
        private const string Udt = "UltimateDatetimeDLL", Loc = "LocalDatetimeDLL";
        private const CallingConvention C = CallingConvention.Cdecl;

        static Native()
        {
            // LocalDatetimeDLL uses UltimateDatetimeDLL, so load that first
            if (getTickBits() != 64 || getMaxTZNameLength() != 33 || sizeof(CUtc) != 40 || sizeof(CLocal) != 48 ||
                sizeof(CRel) != 40 || sizeof(CCal) != 40 || sizeof(CRelCal) != 32 || sizeof(CLocalCal) != 88)
                throw new InvalidOperationException("The Ultimate Datetime C libraries do not match this assembly.");
        }

        [DllImport(Udt, CallingConvention = C)] internal static extern int getTickBits();
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc readUTCDatetime(byte[] text, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr asISOUTCDatetime(CUtc value, byte* buffer);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr getLibraryVersion();
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel readTAIRelDatetime(byte[] text);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRelCal readRelCalCoords(byte[] text);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUnix unixTimeOfUTCDatetime(CUtc value);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc createUTCDatetimeFromUnixTime(long seconds, uint nanosecond, uint attosecond, sbyte precision, sbyte uncertainty, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CJulian julianDateOfUTCDatetime(CUtc value);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc createUTCDatetimeFromJulianDate(long day, double fraction, sbyte precision, sbyte uncertainty, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CGps gpsTimeOfUTCDatetime(CUtc value);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc createUTCDatetimeFromGPSTime(long week, uint second, uint nanosecond, uint attosecond, sbyte precision, sbyte uncertainty, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc roundUTCDatetime(CUtc value, sbyte precision, byte count, byte mode);
        [DllImport(Udt, CallingConvention = C)] internal static extern int commonRangeUTCDatetimes(CUtc[] times, int count, out CUtc earliest, out CUtc latest);
        [DllImport(Udt, CallingConvention = C)] internal static extern double probabilityLessUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CDate getLastLeapSecond();
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc createUTCDatetime(sbyte gigayear, int year, byte month, byte day, byte hour, byte minute, byte second, uint nanosecond, uint attosecond, sbyte precision, sbyte uncertainty, uint calendar, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc createUTCDatetimeFromDayFrac(sbyte gigayear, int year, byte month, byte day, double fraction, sbyte precision, sbyte uncertainty, uint calendar, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc createUTCDatetimeFromSecondFrac(sbyte gigayear, int year, byte month, byte day, byte hour, byte minute, double seconds, sbyte precision, sbyte uncertainty, uint calendar, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc createUTCDatetimeFromCalCoords(CCal value, sbyte precision, sbyte uncertainty, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc deriveUTCDatetime(CTicks ticks, sbyte precision, sbyte uncertainty, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr asStringUTCDatetime(CUtc value, byte* buffer, uint calendar);
        [DllImport(Udt, CallingConvention = C)] internal static extern uint getUTCNanosecond(CUtc value);
        [DllImport(Udt, CallingConvention = C)] internal static extern uint getUTCAttosecond(CUtc value);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc adjustUTCDatetime(CUtc value);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel diffUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern CRel diffLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc addRelToUTCDatetime(CUtc a, CRel b, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc subtractRelFromUTCDatetime(CUtc a, CRel b, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc addRelCalToUTCDatetime(CUtc a, CRelCal b, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUtc subtractRelCalFromUTCDatetime(CUtc a, CRelCal b, byte futureAdjust);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel createTAIRelDatetime(ushort gigadays, uint days, byte hours, byte minutes, byte seconds, uint nanoseconds, uint attoseconds, int isNegative, sbyte precision, sbyte uncertainty);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel createTAIRelDatetimeFromDayFrac(double days, sbyte precision, sbyte uncertainty);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel createTAIRelDatetimeFromSecondFrac(double seconds, sbyte precision, sbyte uncertainty);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr asStringTAIRelDatetime(CRel value, byte* buffer);
        [DllImport(Udt, CallingConvention = C)] internal static extern double doubleSecondsRelDatetime(CRel value);
        [DllImport(Udt, CallingConvention = C)] internal static extern double secondsUncertainty(sbyte uncertainty, sbyte precision, sbyte isRelDatetime);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel addRelDatetimes(CRel a, CRel b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel subtractRelDatetimes(CRel a, CRel b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel negateRelDatetime(CRel a);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel intMultRelDatetime(int n, CRel a);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRel doubleMultRelDatetime(CUncertain n, CRel a);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUncertain ratioRelDatetimes(CRel a, CRel b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRelCal createRelCalCoords(byte gigayears, uint years, uint months, uint days, uint hours, uint minutes, uint seconds, uint nanoseconds, uint attoseconds, byte isNegative, sbyte precision, sbyte uncertainty, byte endOfMonth);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr asStringRelCalCoords(CRelCal value, byte* buffer);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRelCal negateRelCalCoords(CRelCal a);
        [DllImport(Udt, CallingConvention = C)] internal static extern CDate createDateCoords(sbyte gigayear, int year, byte month, byte day, uint calendar);
        [DllImport(Udt, CallingConvention = C)] internal static extern CDate createDateCoordsFromDayOfYear(sbyte gigayear, int year, uint dayOfYear, uint calendar);
        [DllImport(Udt, CallingConvention = C)] internal static extern CDate createDateCoordsFromWeekdayRule(sbyte gigayear, int year, byte month, byte after, byte week, byte weekday, uint calendar);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isValidCalendar(uint calendar);
        [DllImport(Udt, CallingConvention = C)] internal static extern CDate convertToCalendar(CDate value, uint calendar);
        [DllImport(Udt, CallingConvention = C)] internal static extern byte dayOfTheWeek(CDate value);
        [DllImport(Udt, CallingConvention = C)] internal static extern uint dayOfYearFromDate(CDate value);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr asStringDateCoords(CDate value, byte* buffer);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr asStringCalCoords(CCal value, byte* buffer);
        [DllImport(Udt, CallingConvention = C)] internal static extern CCal createCalCoords(sbyte gigayear, int year, byte month, byte day, byte hour, byte minute, byte second, uint nanosecond, uint attosecond, uint calendar);
        [DllImport(Udt, CallingConvention = C)] internal static extern CCal convertCalToCalendar(CCal value, uint calendar);
        [DllImport(Udt, CallingConvention = C)] internal static extern CCal addRelCalToCalCoords(CCal a, CRelCal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CCal subtractRelCalFromCalCoords(CCal a, CRelCal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRelCal diffCalCoords(CCal a, CCal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CRelCal calendarDifferenceUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern CRelCal calendarDifferenceLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Loc, CallingConvention = C)] internal static extern CRel utcOffsetOfLocalDatetime(CLocal x);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUncertain createUncertainDouble(double value, double precision, double uncertainty);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr asStringUncertainDouble(CUncertain value);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUncertain negateUncertainDouble(CUncertain a);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUncertain addUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUncertain subtractUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUncertain multiplyUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern CUncertain divideUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr reportUTCConstructionError(ushort code, byte* buffer, int size, int failTest);
        [DllImport(Udt, CallingConvention = C)] internal static extern IntPtr reportTAIRelConstructionError(byte code, byte* buffer, int size, int failTest);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isEqualRelDatetimes(CRel a, CRel b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isLessRelDatetimes(CRel a, CRel b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isEqualDateCoords(CDate a, CDate b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isLessDateCoords(CDate a, CDate b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isEqualCalCoords(CCal a, CCal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isLessCalCoords(CCal a, CCal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustEqualUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int mustEqualLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mayNotEqualUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int mayNotEqualLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isEqualMidpointUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isEqualMidpointLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isNotEqualMidpointUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isNotEqualMidpointLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int canEqualUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int canEqualLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int cannotEqualUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int cannotEqualLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isEqualRangeUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isEqualRangeLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isNotEqualRangeUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isNotEqualRangeLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustBeGreaterUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int mustBeGreaterLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mayBeLessOrEqualUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int mayBeLessOrEqualLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isGreaterMidpointUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isGreaterMidpointLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isLessOrEqualMidpointUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isLessOrEqualMidpointLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int canBeGreaterUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int canBeGreaterLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustBeLessOrEqualUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int mustBeLessOrEqualLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustBeLessUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int mustBeLessLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mayBeGreaterOrEqualUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int mayBeGreaterOrEqualLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isLessMidpointUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isLessMidpointLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isGreaterOrEqualMidpointUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isGreaterOrEqualMidpointLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int canBeLessUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int canBeLessLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustBeGreaterOrEqualUTCDatetimes(CUtc a, CUtc b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int mustBeGreaterOrEqualLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustEqualUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mayNotEqualUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isEqualMidpointUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isNotEqualMidpointUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int canEqualUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int cannotEqualUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isEqualRangeUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isNotEqualRangeUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustBeGreaterUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mayBeLessOrEqualUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isGreaterMidpointUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isLessOrEqualMidpointUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int canBeGreaterUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustBeLessOrEqualUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustBeLessUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mayBeGreaterOrEqualUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isLessMidpointUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int isGreaterOrEqualMidpointUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int canBeLessUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Udt, CallingConvention = C)] internal static extern int mustBeGreaterOrEqualUncertainDoubles(CUncertain a, CUncertain b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int getMaxTZNameLength();
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr getTimeZoneName(uint zone, uint name);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal createLocalDatetime(sbyte gigayear, int year, byte month, byte day, byte hour, byte minute, byte second, uint nanosecond, uint attosecond, sbyte precision, sbyte uncertainty, uint calendar, byte[] zone, byte frame, byte bOrA, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal createLocalDatetimeFromUTCDatetime(CUtc value, byte[] zone, byte frame, uint calendar, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal createLocalDatetimeFromLocalCalCoordsDT(CLocalCal value, sbyte precision, sbyte uncertainty);
        [DllImport(Loc, CallingConvention = C)] internal static extern CUtc createUTCDatetimeFromLocalDatetime(CLocal value);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocalCal createLocalCalCoordsDTFromLocalDatetime(CLocal value);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal translateLocalDatetime(CLocal value, byte[] zone, byte frame);
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr asStringLocalDatetime(CLocal value, byte* buffer);
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr getLDTTimeZoneName(CLocal value);
        [DllImport(Loc, CallingConvention = C)] internal static extern uint getLDTNanoSecond(CLocal value);
        [DllImport(Loc, CallingConvention = C)] internal static extern uint getLDTAttosecond(CLocal value);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal adjustLocalDatetime(CLocal value);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal readLocalDatetime(byte[] text, byte[] zone, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr asISOLocalDatetime(CLocal value, byte* buffer);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal nextClockChange(CLocal value);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal previousClockChange(CLocal value);
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr getTimeZoneDataVersion();
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr getTimeZoneAbbreviation(CLocal value, byte* buffer);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal roundLocalDatetime(CLocal value, sbyte precision, byte count, byte mode);
        [DllImport(Loc, CallingConvention = C)] internal static extern int commonRangeLocalDatetimes(CLocal[] times, int count, out CLocal earliest, out CLocal latest);
        [DllImport(Loc, CallingConvention = C)] internal static extern double probabilityLessLocalDatetimes(CLocal a, CLocal b);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal addRelToLocalDatetime(CLocal a, CRel b, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal subtractRelFromLocalDatetime(CLocal a, CRel b, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal addRelCalToLocalDatetime(CLocal a, CRelCal b, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocal subtractRelCalFromLocalDatetime(CLocal a, CRelCal b, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocalCal createLocalCalCoordsDTFromCalCoords(CCal value, byte[] zone, byte frame, byte bOrA, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CUtc createUTCDatetimeFromLocalCalCoordsDT(CLocalCal value, sbyte precision, sbyte uncertainty);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocalCal translateLocalCalCoordsDT(CLocalCal value, byte[] zone, byte frame);
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr asStringLocalCalCoordsDT(CLocalCal value, byte* buffer);
        [DllImport(Loc, CallingConvention = C)] internal static extern CRel diffLocalCalCoordsDTs(CLocalCal a, CLocalCal b);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocalCal addRelToLocalCalCoordsDT(CLocalCal a, CRel b, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocalCal subtractRelFromLocalCalCoordsDT(CLocalCal a, CRel b, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocalCal addRelCalToLocalCalCoordsDT(CLocalCal a, CRelCal b, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern CLocalCal subtractRelCalFromLocalCalCoordsDT(CLocalCal a, CRelCal b, byte futureAdjust);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isEqualLocalCalCoordsDT(CLocalCal a, CLocalCal b);
        [DllImport(Loc, CallingConvention = C)] internal static extern int isLessLocalCalCoordsDT(CLocalCal a, CLocalCal b);
        [DllImport(Loc, CallingConvention = C)] internal static extern COffset createUTCOffset(byte isNegative, byte days, byte hours, byte minutes, byte seconds, byte hundredths, byte[] type);
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr asStringUTCOffset(COffset value);
        [DllImport(Loc, CallingConvention = C)] internal static extern COffset addUTCOffsets(COffset a, COffset b);
        [DllImport(Loc, CallingConvention = C)] internal static extern COffset subtractUTCOffsets(COffset a, COffset b);
        [DllImport(Loc, CallingConvention = C)] internal static extern COffset negateUTCOffset(COffset a);
        [DllImport(Loc, CallingConvention = C)] internal static extern CCal offsetCalCoords(CCal a, COffset b);
        [DllImport(Loc, CallingConvention = C)] internal static extern IntPtr reportUTCOffsetConstructionError(byte code, byte* buffer, int size, int failTest);

        // Conversions to the C types.  A value outside of the range of a C type becomes its limit, which is never valid,
        //  so the C library reports an error instead of receiving a different number.

        internal const long E9 = 1000000000;
        internal const ulong E18 = 1000000000000000000;
        internal static byte Byte(long value) => value < 0 || value > 255 ? (byte)255 : (byte)value;
        internal static sbyte Signed(long value) => (sbyte)Math.Max(-128, Math.Min(127, value));
        internal static uint Fraction(long value) => value < 0 || value > E9 ? (uint)E9 : (uint)value;
        internal static uint Calendar(Calendar value) => (long)value >= 0 && (long)value < E9 ? (uint)value : 3; // 3 is not a calendar
        internal static uint CheckedCalendar(Calendar value)
        {
            uint number = Calendar(value);
            if (isValidCalendar(number) == 0) Raise((int)ErrorCode.Calendar);
            return number;
        }
        internal static sbyte Gigayear(long year) => Signed(year / E9);
        internal static int YearOfGigayear(long year) => (int)(year % E9);
        internal static double Finite(double value) =>
            double.IsNaN(value) || double.IsInfinity(value) ? throw new DatetimeException("The number must be finite", 0) : value;
        internal static byte[] Text(string value)
        {
            if (value == null) throw new ArgumentNullException(nameof(value));
            byte[] bytes = new byte[value.Length + 1];
            for (int i = 0; i < value.Length; i++) bytes[i] = value[i] > 0 && value[i] < 128 ? (byte)value[i] : (byte)'?';
            return bytes;
        }

        // Conversions from the C types

        internal static string Text(IntPtr text) => Marshal.PtrToStringAnsi(text) ?? "";
        internal static string Clean(string text)
        {
            text = text.Replace("+/-", "±");
            int at;
            while ((at = text.IndexOf('^')) >= 0)
            {
                // Show 10^-05 as 10⁻⁵
                int end = at + 1;
                bool negative = end < text.Length && text[end] == '-';
                if (negative) end++;
                int start = end;
                while (end < text.Length && char.IsDigit(text[end])) end++;
                string digits = text.Substring(start, end - start).TrimStart('0');
                var raised = new System.Text.StringBuilder(negative ? "⁻" : "");
                foreach (char digit in digits.Length == 0 ? "0" : digits) raised.Append("⁰¹²³⁴⁵⁶⁷⁸⁹"[digit - '0']);
                text = text.Substring(0, at) + raised + text.Substring(end);
            }
            return text;
        }
        internal static string WithoutZone(string text) => Clean(text.Replace(" UTC", "").Replace(" Universal", ""));

        // Errors

        internal static void Raise(int code)
        {
            byte* buffer = stackalloc byte[1600];
            string message = Text(reportUTCConstructionError((ushort)code, buffer, 1600, 0)).Replace("FAILED ", "");
            switch ((ErrorCode)code)
            {
                case ErrorCode.Skipped:
                    throw new SkippedTimeException("The clocks went forward and skipped this local time", code);
                case ErrorCode.Repeated:
                    throw new RepeatedTimeException("The clocks went back, so this local time happened twice.  Use occurrence: Occurrence.First or Occurrence.Second.", code);
                case ErrorCode.BeforeBigBang:
                case ErrorCode.AfterLastDate:
                    throw new DateRangeException(message, code);
            }
            if (((ErrorCode)code & ErrorCode.Precision) != 0)
                message += ".  The largest uncertainty is 59 seconds, 59 minutes, 23 hours, 29 days or 11 months, and 9 of any other unit.  " +
                    "E.g., for 50 megayears, use a precision of 12, which is 10 megayears, and 5.";
            throw new DatetimeException(message, code);
        }
        /// <summary>Text to read.  The C library has +/- for the plus-minus sign.</summary>
        internal static byte[] DateText(string text) => Text((text ?? throw new ArgumentNullException(nameof(text))).Replace("±", "+/-"));
        /// <summary>For text that is not a length of time</summary>
        internal static void CheckLength(int code, string text, string form)
        {
            if (code == 0x03) throw new DatetimeException("\"" + text + "\" is not a length of time that can be read.  Use a form such as " + form + ".", (int)ErrorCode.Unreadable);
        }
        /// <summary>For text that could not be read</summary>
        internal static void RaiseReading(int code, string text)
        {
            if (code == (int)ErrorCode.Unreadable)
                throw new DatetimeException("\"" + text + "\" is not a date and time that can be read.  Use a form such as 20190304, 2019-03-04 10:00 or 4-Mar-2019 10:00 ± 5 minutes.", code);
            if (code == (int)ErrorCode.Repeated)
                throw new RepeatedTimeException("The clocks went back, so the local time in \"" + text + "\" happened twice.  Add (-) for the first or (+) for the second, or the offset from UTC, such as -04:00.", code);
            Raise(code);
        }
        internal static void RaiseRelative(int code)
        {
            byte* buffer = stackalloc byte[1600];
            string message = Text(reportTAIRelConstructionError((byte)code, buffer, 1600, 0)).Replace("FAILED ", "");
            throw code == 1 ? new DateRangeException(message, 0) : new DatetimeException(message, 0);
        }
        internal static CUtc Valid(CUtc value) { if (value.Init != 0) Raise(value.Init); return value; }
        internal static CLocal Valid(CLocal value) { if (value.Init != 0) Raise(value.Init); return value; }
        internal static CLocalCal Valid(CLocalCal value) { if (value.Init != 0) Raise(value.Init); return value; }
        internal static CCal Valid(CCal value) { if (value.Init != 0) Raise(value.Init); return value; }
        internal static CDate Valid(CDate value) { if (value.Init != 0) Raise(value.Init); return value; }
        internal static CRel Valid(CRel value) { if (value.Init != 0) RaiseRelative(value.Init); return value; }
        internal static CRelCal Valid(CRelCal value)
        {
            if (value.Init == 0x40) throw new DatetimeException("Invalid end of month convention", 0);
            if (value.Init != 0) RaiseRelative(value.Init);
            return value;
        }
        internal static COffset Valid(COffset value)
        {
            if (value.Init == 0) return value;
            byte* buffer = stackalloc byte[1600];
            throw new DatetimeException(Text(reportUTCOffsetConstructionError(value.Init, buffer, 1600, 0)).Replace("FAILED ", ""), 0);
        }

        // Saving

        internal static byte[] ToBytes<T>(T value) where T : unmanaged
        {
            byte[] bytes = new byte[sizeof(T)];
            fixed (byte* p = bytes) *(T*)p = value;
            return bytes;
        }
        internal static T FromBytes<T>(byte[] bytes) where T : unmanaged
        {
            if (bytes == null) throw new ArgumentNullException(nameof(bytes));
            if (bytes.Length != sizeof(T)) throw new ArgumentException("A saved value of this type has " + sizeof(T) + " bytes, not " + bytes.Length);
            fixed (byte* p = bytes) return *(T*)p;
        }
    }
}

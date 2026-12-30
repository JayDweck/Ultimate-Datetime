// The 20 comparisons that consider uncertainty, and the operators.  Each class has the same ones.
using System;

namespace UltimateDatetime
{
    public sealed partial class UTCDatetime
    {
        /// <summary>Whether they must be equal, which is only possible if both are exact</summary>
        public bool MustEqual(UTCDatetime other) => Native.mustEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether they might not be equal</summary>
        public bool MayNotEqual(UTCDatetime other) => Native.mayNotEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the midpoints are equal, ignoring uncertainty</summary>
        public bool IsEqualMidpoint(UTCDatetime other) => Native.isEqualMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the midpoints are different, ignoring uncertainty</summary>
        public bool IsNotEqualMidpoint(UTCDatetime other) => Native.isNotEqualMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether they can be equal: the ranges overlap</summary>
        public bool CanEqual(UTCDatetime other) => Native.canEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether they cannot be equal: the ranges do not overlap</summary>
        public bool CannotEqual(UTCDatetime other) => Native.cannotEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the ranges are the same, as with ==</summary>
        public bool IsEqualRange(UTCDatetime other) => Native.isEqualRangeUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the ranges are different, as with !=</summary>
        public bool IsNotEqualRange(UTCDatetime other) => Native.isNotEqualRangeUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this must be greater, as with &gt;</summary>
        public bool MustBeGreater(UTCDatetime other) => Native.mustBeGreaterUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this can be less or equal</summary>
        public bool MayBeLessOrEqual(UTCDatetime other) => Native.mayBeLessOrEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this has the greater midpoint</summary>
        public bool IsGreaterMidpoint(UTCDatetime other) => Native.isGreaterMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the midpoint is less or equal</summary>
        public bool IsLessOrEqualMidpoint(UTCDatetime other) => Native.isLessOrEqualMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this can be greater</summary>
        public bool CanBeGreater(UTCDatetime other) => Native.canBeGreaterUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this must be less or equal, as with &lt;=</summary>
        public bool MustBeLessOrEqual(UTCDatetime other) => Native.mustBeLessOrEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this must be less, as with &lt;</summary>
        public bool MustBeLess(UTCDatetime other) => Native.mustBeLessUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this can be greater or equal</summary>
        public bool MayBeGreaterOrEqual(UTCDatetime other) => Native.mayBeGreaterOrEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this has the lesser midpoint</summary>
        public bool IsLessMidpoint(UTCDatetime other) => Native.isLessMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the midpoint is greater or equal</summary>
        public bool IsGreaterOrEqualMidpoint(UTCDatetime other) => Native.isGreaterOrEqualMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this can be less</summary>
        public bool CanBeLess(UTCDatetime other) => Native.canBeLessUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this must be greater or equal, as with &gt;=</summary>
        public bool MustBeGreaterOrEqual(UTCDatetime other) => Native.mustBeGreaterOrEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>The same value: both the instant and the uncertainty are the same</summary>
        public static bool operator ==(UTCDatetime? a, UTCDatetime? b) => a is null ? b is null : !(b is null) && a.IsEqualRange(b);
        /// <summary>Not the same value</summary>
        public static bool operator !=(UTCDatetime? a, UTCDatetime? b) => !(a == b);
        /// <summary>Whether a must be less</summary>
        public static bool operator <(UTCDatetime a, UTCDatetime b) => a.MustBeLess(b);
        /// <summary>Whether a must be less or equal</summary>
        public static bool operator <=(UTCDatetime a, UTCDatetime b) => a.MustBeLessOrEqual(b);
        /// <summary>Whether a must be greater</summary>
        public static bool operator >(UTCDatetime a, UTCDatetime b) => a.MustBeGreater(b);
        /// <summary>Whether a must be greater or equal</summary>
        public static bool operator >=(UTCDatetime a, UTCDatetime b) => a.MustBeGreaterOrEqual(b);
    }

    public sealed partial class LocalDatetime
    {
        /// <summary>Whether they must be equal, which is only possible if both are exact</summary>
        public bool MustEqual(UTCDatetime other) => Native.mustEqualUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether they might not be equal</summary>
        public bool MayNotEqual(UTCDatetime other) => Native.mayNotEqualUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the midpoints are equal, ignoring uncertainty</summary>
        public bool IsEqualMidpoint(UTCDatetime other) => Native.isEqualMidpointUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the midpoints are different, ignoring uncertainty</summary>
        public bool IsNotEqualMidpoint(UTCDatetime other) => Native.isNotEqualMidpointUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether they can be equal: the ranges overlap</summary>
        public bool CanEqual(UTCDatetime other) => Native.canEqualUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether they cannot be equal: the ranges do not overlap</summary>
        public bool CannotEqual(UTCDatetime other) => Native.cannotEqualUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the ranges are the same, as with ==</summary>
        public bool IsEqualRange(UTCDatetime other) => Native.isEqualRangeUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the ranges are different, as with !=</summary>
        public bool IsNotEqualRange(UTCDatetime other) => Native.isNotEqualRangeUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this must be greater, as with &gt;</summary>
        public bool MustBeGreater(UTCDatetime other) => Native.mustBeGreaterUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this can be less or equal</summary>
        public bool MayBeLessOrEqual(UTCDatetime other) => Native.mayBeLessOrEqualUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this has the greater midpoint</summary>
        public bool IsGreaterMidpoint(UTCDatetime other) => Native.isGreaterMidpointUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the midpoint is less or equal</summary>
        public bool IsLessOrEqualMidpoint(UTCDatetime other) => Native.isLessOrEqualMidpointUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this can be greater</summary>
        public bool CanBeGreater(UTCDatetime other) => Native.canBeGreaterUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this must be less or equal, as with &lt;=</summary>
        public bool MustBeLessOrEqual(UTCDatetime other) => Native.mustBeLessOrEqualUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this must be less, as with &lt;</summary>
        public bool MustBeLess(UTCDatetime other) => Native.mustBeLessUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this can be greater or equal</summary>
        public bool MayBeGreaterOrEqual(UTCDatetime other) => Native.mayBeGreaterOrEqualUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this has the lesser midpoint</summary>
        public bool IsLessMidpoint(UTCDatetime other) => Native.isLessMidpointUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether the midpoint is greater or equal</summary>
        public bool IsGreaterOrEqualMidpoint(UTCDatetime other) => Native.isGreaterOrEqualMidpointUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this can be less</summary>
        public bool CanBeLess(UTCDatetime other) => Native.canBeLessUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>Whether this must be greater or equal, as with &gt;=</summary>
        public bool MustBeGreaterOrEqual(UTCDatetime other) => Native.mustBeGreaterOrEqualUTCDatetimes(ToUtc().Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <summary>The same value: both the instant and the uncertainty are the same</summary>
        public static bool operator ==(LocalDatetime? a, LocalDatetime? b) => a is null ? b is null : !(b is null) && a.IsEqualRange(b);
        /// <summary>Not the same value</summary>
        public static bool operator !=(LocalDatetime? a, LocalDatetime? b) => !(a == b);
        /// <summary>Whether a must be less</summary>
        public static bool operator <(LocalDatetime a, LocalDatetime b) => a.MustBeLess(b);
        /// <summary>Whether a must be less or equal</summary>
        public static bool operator <=(LocalDatetime a, LocalDatetime b) => a.MustBeLessOrEqual(b);
        /// <summary>Whether a must be greater</summary>
        public static bool operator >(LocalDatetime a, LocalDatetime b) => a.MustBeGreater(b);
        /// <summary>Whether a must be greater or equal</summary>
        public static bool operator >=(LocalDatetime a, LocalDatetime b) => a.MustBeGreaterOrEqual(b);
        /// <summary>The same value: both the instant and the uncertainty are the same</summary>
        public static bool operator ==(LocalDatetime? a, UTCDatetime? b) => a is null ? b is null : !(b is null) && a.IsEqualRange(b);
        /// <summary>Not the same value</summary>
        public static bool operator !=(LocalDatetime? a, UTCDatetime? b) => !(a == b);
        /// <summary>Whether a must be less</summary>
        public static bool operator <(LocalDatetime a, UTCDatetime b) => a.MustBeLess(b);
        /// <summary>Whether a must be less or equal</summary>
        public static bool operator <=(LocalDatetime a, UTCDatetime b) => a.MustBeLessOrEqual(b);
        /// <summary>Whether a must be greater</summary>
        public static bool operator >(LocalDatetime a, UTCDatetime b) => a.MustBeGreater(b);
        /// <summary>Whether a must be greater or equal</summary>
        public static bool operator >=(LocalDatetime a, UTCDatetime b) => a.MustBeGreaterOrEqual(b);
        /// <summary>The same value: both the instant and the uncertainty are the same</summary>
        public static bool operator ==(UTCDatetime? a, LocalDatetime? b) => a is null ? b is null : !(b is null) && a.IsEqualRange(b);
        /// <summary>Not the same value</summary>
        public static bool operator !=(UTCDatetime? a, LocalDatetime? b) => !(a == b);
        /// <summary>Whether a must be less</summary>
        public static bool operator <(UTCDatetime a, LocalDatetime b) => a.MustBeLess(b);
        /// <summary>Whether a must be less or equal</summary>
        public static bool operator <=(UTCDatetime a, LocalDatetime b) => a.MustBeLessOrEqual(b);
        /// <summary>Whether a must be greater</summary>
        public static bool operator >(UTCDatetime a, LocalDatetime b) => a.MustBeGreater(b);
        /// <summary>Whether a must be greater or equal</summary>
        public static bool operator >=(UTCDatetime a, LocalDatetime b) => a.MustBeGreaterOrEqual(b);
    }

    public sealed partial class UncertainDouble
    {
        /// <summary>Whether they must be equal, which is only possible if both are exact</summary>
        public bool MustEqual(UncertainDouble other) => Native.mustEqualUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether they might not be equal</summary>
        public bool MayNotEqual(UncertainDouble other) => Native.mayNotEqualUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether the midpoints are equal, ignoring uncertainty</summary>
        public bool IsEqualMidpoint(UncertainDouble other) => Native.isEqualMidpointUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether the midpoints are different, ignoring uncertainty</summary>
        public bool IsNotEqualMidpoint(UncertainDouble other) => Native.isNotEqualMidpointUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether they can be equal: the ranges overlap</summary>
        public bool CanEqual(UncertainDouble other) => Native.canEqualUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether they cannot be equal: the ranges do not overlap</summary>
        public bool CannotEqual(UncertainDouble other) => Native.cannotEqualUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether the ranges are the same, as with ==</summary>
        public bool IsEqualRange(UncertainDouble other) => Native.isEqualRangeUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether the ranges are different, as with !=</summary>
        public bool IsNotEqualRange(UncertainDouble other) => Native.isNotEqualRangeUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this must be greater, as with &gt;</summary>
        public bool MustBeGreater(UncertainDouble other) => Native.mustBeGreaterUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this can be less or equal</summary>
        public bool MayBeLessOrEqual(UncertainDouble other) => Native.mayBeLessOrEqualUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this has the greater midpoint</summary>
        public bool IsGreaterMidpoint(UncertainDouble other) => Native.isGreaterMidpointUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether the midpoint is less or equal</summary>
        public bool IsLessOrEqualMidpoint(UncertainDouble other) => Native.isLessOrEqualMidpointUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this can be greater</summary>
        public bool CanBeGreater(UncertainDouble other) => Native.canBeGreaterUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this must be less or equal, as with &lt;=</summary>
        public bool MustBeLessOrEqual(UncertainDouble other) => Native.mustBeLessOrEqualUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this must be less, as with &lt;</summary>
        public bool MustBeLess(UncertainDouble other) => Native.mustBeLessUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this can be greater or equal</summary>
        public bool MayBeGreaterOrEqual(UncertainDouble other) => Native.mayBeGreaterOrEqualUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this has the lesser midpoint</summary>
        public bool IsLessMidpoint(UncertainDouble other) => Native.isLessMidpointUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether the midpoint is greater or equal</summary>
        public bool IsGreaterOrEqualMidpoint(UncertainDouble other) => Native.isGreaterOrEqualMidpointUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this can be less</summary>
        public bool CanBeLess(UncertainDouble other) => Native.canBeLessUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>Whether this must be greater or equal, as with &gt;=</summary>
        public bool MustBeGreaterOrEqual(UncertainDouble other) => Native.mustBeGreaterOrEqualUncertainDoubles(C, (other ?? throw new ArgumentNullException(nameof(other))).C) != 0;
        /// <summary>The same value: both the number and the uncertainty are the same</summary>
        public static bool operator ==(UncertainDouble? a, UncertainDouble? b) => a is null ? b is null : !(b is null) && a.IsEqualRange(b);
        /// <summary>Not the same value</summary>
        public static bool operator !=(UncertainDouble? a, UncertainDouble? b) => !(a == b);
        /// <summary>Whether a must be less</summary>
        public static bool operator <(UncertainDouble a, UncertainDouble b) => a.MustBeLess(b);
        /// <summary>Whether a must be less or equal</summary>
        public static bool operator <=(UncertainDouble a, UncertainDouble b) => a.MustBeLessOrEqual(b);
        /// <summary>Whether a must be greater</summary>
        public static bool operator >(UncertainDouble a, UncertainDouble b) => a.MustBeGreater(b);
        /// <summary>Whether a must be greater or equal</summary>
        public static bool operator >=(UncertainDouble a, UncertainDouble b) => a.MustBeGreaterOrEqual(b);
    }
}

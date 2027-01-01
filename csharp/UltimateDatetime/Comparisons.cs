// The 20 comparisons that consider uncertainty, and the operators.  Each class has the same ones.
using System;

namespace UltimateDatetime
{
    public sealed partial class UTCDatetime
    {
        /// <summary>Whether they must be equal, which is only possible if both are exact</summary>
        public bool MustEqual(UTCDatetime other) => Native.mustEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustEqual(UTCDatetime)"/>
        public bool MustEqual(LocalDatetime other) => InUtcZone.MustEqual(other);
        /// <summary>Whether they might not be equal</summary>
        public bool MayNotEqual(UTCDatetime other) => Native.mayNotEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MayNotEqual(UTCDatetime)"/>
        public bool MayNotEqual(LocalDatetime other) => InUtcZone.MayNotEqual(other);
        /// <summary>Whether the midpoints are equal, ignoring uncertainty</summary>
        public bool IsEqualMidpoint(UTCDatetime other) => Native.isEqualMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsEqualMidpoint(UTCDatetime)"/>
        public bool IsEqualMidpoint(LocalDatetime other) => InUtcZone.IsEqualMidpoint(other);
        /// <summary>Whether the midpoints are different, ignoring uncertainty</summary>
        public bool IsNotEqualMidpoint(UTCDatetime other) => Native.isNotEqualMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsNotEqualMidpoint(UTCDatetime)"/>
        public bool IsNotEqualMidpoint(LocalDatetime other) => InUtcZone.IsNotEqualMidpoint(other);
        /// <summary>Whether they can be equal: the ranges overlap</summary>
        public bool CanEqual(UTCDatetime other) => Native.canEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="CanEqual(UTCDatetime)"/>
        public bool CanEqual(LocalDatetime other) => InUtcZone.CanEqual(other);
        /// <summary>Whether they cannot be equal: the ranges do not overlap</summary>
        public bool CannotEqual(UTCDatetime other) => Native.cannotEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="CannotEqual(UTCDatetime)"/>
        public bool CannotEqual(LocalDatetime other) => InUtcZone.CannotEqual(other);
        /// <summary>Whether the ranges are the same, as with ==</summary>
        public bool IsEqualRange(UTCDatetime other) => Native.isEqualRangeUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsEqualRange(UTCDatetime)"/>
        public bool IsEqualRange(LocalDatetime other) => InUtcZone.IsEqualRange(other);
        /// <summary>Whether the ranges are different, as with !=</summary>
        public bool IsNotEqualRange(UTCDatetime other) => Native.isNotEqualRangeUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsNotEqualRange(UTCDatetime)"/>
        public bool IsNotEqualRange(LocalDatetime other) => InUtcZone.IsNotEqualRange(other);
        /// <summary>Whether this must be greater, as with &gt;</summary>
        public bool MustBeGreater(UTCDatetime other) => Native.mustBeGreaterUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustBeGreater(UTCDatetime)"/>
        public bool MustBeGreater(LocalDatetime other) => InUtcZone.MustBeGreater(other);
        /// <summary>Whether this can be less or equal</summary>
        public bool MayBeLessOrEqual(UTCDatetime other) => Native.mayBeLessOrEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MayBeLessOrEqual(UTCDatetime)"/>
        public bool MayBeLessOrEqual(LocalDatetime other) => InUtcZone.MayBeLessOrEqual(other);
        /// <summary>Whether this has the greater midpoint</summary>
        public bool IsGreaterMidpoint(UTCDatetime other) => Native.isGreaterMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsGreaterMidpoint(UTCDatetime)"/>
        public bool IsGreaterMidpoint(LocalDatetime other) => InUtcZone.IsGreaterMidpoint(other);
        /// <summary>Whether the midpoint is less or equal</summary>
        public bool IsLessOrEqualMidpoint(UTCDatetime other) => Native.isLessOrEqualMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsLessOrEqualMidpoint(UTCDatetime)"/>
        public bool IsLessOrEqualMidpoint(LocalDatetime other) => InUtcZone.IsLessOrEqualMidpoint(other);
        /// <summary>Whether this can be greater</summary>
        public bool CanBeGreater(UTCDatetime other) => Native.canBeGreaterUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="CanBeGreater(UTCDatetime)"/>
        public bool CanBeGreater(LocalDatetime other) => InUtcZone.CanBeGreater(other);
        /// <summary>Whether this must be less or equal, as with &lt;=</summary>
        public bool MustBeLessOrEqual(UTCDatetime other) => Native.mustBeLessOrEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustBeLessOrEqual(UTCDatetime)"/>
        public bool MustBeLessOrEqual(LocalDatetime other) => InUtcZone.MustBeLessOrEqual(other);
        /// <summary>Whether this must be less, as with &lt;</summary>
        public bool MustBeLess(UTCDatetime other) => Native.mustBeLessUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustBeLess(UTCDatetime)"/>
        public bool MustBeLess(LocalDatetime other) => InUtcZone.MustBeLess(other);
        /// <summary>Whether this can be greater or equal</summary>
        public bool MayBeGreaterOrEqual(UTCDatetime other) => Native.mayBeGreaterOrEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MayBeGreaterOrEqual(UTCDatetime)"/>
        public bool MayBeGreaterOrEqual(LocalDatetime other) => InUtcZone.MayBeGreaterOrEqual(other);
        /// <summary>Whether this has the lesser midpoint</summary>
        public bool IsLessMidpoint(UTCDatetime other) => Native.isLessMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsLessMidpoint(UTCDatetime)"/>
        public bool IsLessMidpoint(LocalDatetime other) => InUtcZone.IsLessMidpoint(other);
        /// <summary>Whether the midpoint is greater or equal</summary>
        public bool IsGreaterOrEqualMidpoint(UTCDatetime other) => Native.isGreaterOrEqualMidpointUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsGreaterOrEqualMidpoint(UTCDatetime)"/>
        public bool IsGreaterOrEqualMidpoint(LocalDatetime other) => InUtcZone.IsGreaterOrEqualMidpoint(other);
        /// <summary>Whether this can be less</summary>
        public bool CanBeLess(UTCDatetime other) => Native.canBeLessUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="CanBeLess(UTCDatetime)"/>
        public bool CanBeLess(LocalDatetime other) => InUtcZone.CanBeLess(other);
        /// <summary>Whether this must be greater or equal, as with &gt;=</summary>
        public bool MustBeGreaterOrEqual(UTCDatetime other) => Native.mustBeGreaterOrEqualUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustBeGreaterOrEqual(UTCDatetime)"/>
        public bool MustBeGreaterOrEqual(LocalDatetime other) => InUtcZone.MustBeGreaterOrEqual(other);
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
        public bool MustEqual(LocalDatetime other) => Native.mustEqualLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustEqual(LocalDatetime)"/>
        public bool MustEqual(UTCDatetime other) => MustEqual((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether they might not be equal</summary>
        public bool MayNotEqual(LocalDatetime other) => Native.mayNotEqualLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MayNotEqual(LocalDatetime)"/>
        public bool MayNotEqual(UTCDatetime other) => MayNotEqual((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether the midpoints are equal, ignoring uncertainty</summary>
        public bool IsEqualMidpoint(LocalDatetime other) => Native.isEqualMidpointLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsEqualMidpoint(LocalDatetime)"/>
        public bool IsEqualMidpoint(UTCDatetime other) => IsEqualMidpoint((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether the midpoints are different, ignoring uncertainty</summary>
        public bool IsNotEqualMidpoint(LocalDatetime other) => Native.isNotEqualMidpointLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsNotEqualMidpoint(LocalDatetime)"/>
        public bool IsNotEqualMidpoint(UTCDatetime other) => IsNotEqualMidpoint((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether they can be equal: the ranges overlap</summary>
        public bool CanEqual(LocalDatetime other) => Native.canEqualLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="CanEqual(LocalDatetime)"/>
        public bool CanEqual(UTCDatetime other) => CanEqual((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether they cannot be equal: the ranges do not overlap</summary>
        public bool CannotEqual(LocalDatetime other) => Native.cannotEqualLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="CannotEqual(LocalDatetime)"/>
        public bool CannotEqual(UTCDatetime other) => CannotEqual((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether the ranges are the same, as with ==</summary>
        public bool IsEqualRange(LocalDatetime other) => Native.isEqualRangeLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsEqualRange(LocalDatetime)"/>
        public bool IsEqualRange(UTCDatetime other) => IsEqualRange((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether the ranges are different, as with !=</summary>
        public bool IsNotEqualRange(LocalDatetime other) => Native.isNotEqualRangeLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsNotEqualRange(LocalDatetime)"/>
        public bool IsNotEqualRange(UTCDatetime other) => IsNotEqualRange((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this must be greater, as with &gt;</summary>
        public bool MustBeGreater(LocalDatetime other) => Native.mustBeGreaterLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustBeGreater(LocalDatetime)"/>
        public bool MustBeGreater(UTCDatetime other) => MustBeGreater((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this can be less or equal</summary>
        public bool MayBeLessOrEqual(LocalDatetime other) => Native.mayBeLessOrEqualLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MayBeLessOrEqual(LocalDatetime)"/>
        public bool MayBeLessOrEqual(UTCDatetime other) => MayBeLessOrEqual((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this has the greater midpoint</summary>
        public bool IsGreaterMidpoint(LocalDatetime other) => Native.isGreaterMidpointLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsGreaterMidpoint(LocalDatetime)"/>
        public bool IsGreaterMidpoint(UTCDatetime other) => IsGreaterMidpoint((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether the midpoint is less or equal</summary>
        public bool IsLessOrEqualMidpoint(LocalDatetime other) => Native.isLessOrEqualMidpointLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsLessOrEqualMidpoint(LocalDatetime)"/>
        public bool IsLessOrEqualMidpoint(UTCDatetime other) => IsLessOrEqualMidpoint((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this can be greater</summary>
        public bool CanBeGreater(LocalDatetime other) => Native.canBeGreaterLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="CanBeGreater(LocalDatetime)"/>
        public bool CanBeGreater(UTCDatetime other) => CanBeGreater((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this must be less or equal, as with &lt;=</summary>
        public bool MustBeLessOrEqual(LocalDatetime other) => Native.mustBeLessOrEqualLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustBeLessOrEqual(LocalDatetime)"/>
        public bool MustBeLessOrEqual(UTCDatetime other) => MustBeLessOrEqual((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this must be less, as with &lt;</summary>
        public bool MustBeLess(LocalDatetime other) => Native.mustBeLessLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustBeLess(LocalDatetime)"/>
        public bool MustBeLess(UTCDatetime other) => MustBeLess((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this can be greater or equal</summary>
        public bool MayBeGreaterOrEqual(LocalDatetime other) => Native.mayBeGreaterOrEqualLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MayBeGreaterOrEqual(LocalDatetime)"/>
        public bool MayBeGreaterOrEqual(UTCDatetime other) => MayBeGreaterOrEqual((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this has the lesser midpoint</summary>
        public bool IsLessMidpoint(LocalDatetime other) => Native.isLessMidpointLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsLessMidpoint(LocalDatetime)"/>
        public bool IsLessMidpoint(UTCDatetime other) => IsLessMidpoint((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether the midpoint is greater or equal</summary>
        public bool IsGreaterOrEqualMidpoint(LocalDatetime other) => Native.isGreaterOrEqualMidpointLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="IsGreaterOrEqualMidpoint(LocalDatetime)"/>
        public bool IsGreaterOrEqualMidpoint(UTCDatetime other) => IsGreaterOrEqualMidpoint((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this can be less</summary>
        public bool CanBeLess(LocalDatetime other) => Native.canBeLessLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="CanBeLess(LocalDatetime)"/>
        public bool CanBeLess(UTCDatetime other) => CanBeLess((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>Whether this must be greater or equal, as with &gt;=</summary>
        public bool MustBeGreaterOrEqual(LocalDatetime other) => Native.mustBeGreaterOrEqualLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value) != 0;
        /// <inheritdoc cref="MustBeGreaterOrEqual(LocalDatetime)"/>
        public bool MustBeGreaterOrEqual(UTCDatetime other) => MustBeGreaterOrEqual((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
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

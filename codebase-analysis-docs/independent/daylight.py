"""Compare the offsets and the minutes of daylight saving with Joda-Time: python daylight.py FILE FROM Daylight.java"""
import collections
import sys

import numpy as np
import ultimate_datetime as ud
from ultimate_datetime.arrays import UTCDatetimeArray

from common import counts, differs, finish

rows = collections.defaultdict(list)
for line in open(sys.argv[1]):
    name, *values = line.split()
    rows[name].append([int(v) for v in values])
known = set(ud.time_zones(older_names=True))
for name in sorted(known & set(rows)):
    seconds, offsets, minutes = np.array(rows[name]).T
    here = UTCDatetimeArray.from_datetime64(seconds.astype("M8[s]")).to_zone(name)
    found = here.to_datetime64("ms").astype("i8") - seconds * 1000
    counts["times"] += len(seconds)
    for i in np.nonzero(abs(found - offsets * 1000) > 500)[0]:  # Joda-Time does not have fractions of a second
        differs("offset", name, here[int(i)], offsets[i])
    for i in np.nonzero(here.daylight_saving_minutes != minutes)[0]:
        differs("daylight saving minutes", name, here[int(i)], minutes[i])
finish("Daylight saving")

// Write dates and sums from Java's own calendars, for calendars.py to compare.
//   java -cp CLASSES Calendars FOLDER
import java.io.*;
import java.time.*;
import java.util.*;

public class Calendars {
	static final long DAY = 86400000L;
	static final Random random = new Random(7);

	// A calendar that is Julian until an instant.  Java's own default is 15 October 1582.
	static GregorianCalendar changingAt(long milliseconds) {
		GregorianCalendar c = new GregorianCalendar(TimeZone.getTimeZone("UTC"));
		c.setGregorianChange(new Date(milliseconds));
		return c;
	}

	// year month day dayOfYear weekday
	static String fields(GregorianCalendar c, long day) {
		c.setTimeInMillis(day * DAY);
		int year = c.get(Calendar.YEAR);
		if (c.get(Calendar.ERA) == GregorianCalendar.BC) year = 1 - year;
		return year + " " + (c.get(Calendar.MONTH) + 1) + " " + c.get(Calendar.DAY_OF_MONTH) + " " +
			c.get(Calendar.DAY_OF_YEAR) + " " + (c.get(Calendar.DAY_OF_WEEK) - 1);
	}

	static String date(LocalDate d) {
		return d.getYear() + " " + d.getMonthValue() + " " + d.getDayOfMonth();
	}

	static PrintWriter open(String folder, String name) throws IOException {
		return new PrintWriter(new BufferedWriter(new FileWriter(new File(folder, name))));
	}

	public static void main(String[] args) throws IOException {
		GregorianCalendar gregorian = changingAt(LocalDate.of(1582, 10, 15).toEpochDay() * DAY), julian = changingAt(Long.MAX_VALUE);

		// CALENDAR, the date on the Gregorian calendar, and the same day on the other calendar
		try (PrintWriter out = open(args[0], "calendars.txt")) {
			double[] spans = { 4e5, 4e6, 1e8, 1e11 }; // Days: 1e11 is 274 million years
			for (int i = 0; i < 200000; i++) {
				long day = (long) ((random.nextDouble() * 2 - 1) * spans[i % 4]);
				out.println("1 " + fields(gregorian, day) + " " + fields(julian, day));
			}
			long first = LocalDate.of(1582, 10, 15).toEpochDay(), last = LocalDate.of(4099, 1, 1).toEpochDay();
			long[] real = { first, LocalDate.of(1752, 9, 14).toEpochDay(), LocalDate.of(1918, 2, 14).toEpochDay(),
				LocalDate.of(1923, 3, 1).toEpochDay(), LocalDate.of(1582, 12, 20).toEpochDay(), LocalDate.of(1700, 3, 1).toEpochDay() };
			for (int i = 0; i < 2000; i++) {
				long change = i < real.length ? real[i] : first + (long) (random.nextDouble() * (i % 2 == 0 ? 130000 : last - first));
				julian.setTimeInMillis((change - 1) * DAY);
				long calendar = julian.get(Calendar.YEAR) * 10000L + (julian.get(Calendar.MONTH) + 1) * 100 + julian.get(Calendar.DAY_OF_MONTH);
				GregorianCalendar country = changingAt(change * DAY);
				for (int k = 0; k < 100; k++) {
					long day = change + (k < 30 ? k - 15 : k < 60 ? random.nextInt(800) - 400 : random.nextInt(2000000) - 1000000);
					out.println(calendar + " " + fields(gregorian, day) + " " + fields(country, day));
				}
			}
		}

		// Days since 1970, then the date, for years up to a billion.  java.time is Gregorian for all years.
		try (PrintWriter out = open(args[0], "far.txt")) {
			for (int i = 0; i < 100000; i++) {
				LocalDate d = LocalDate.ofYearDay((int) ((random.nextDouble() * 2 - 1) * (i % 2 == 0 ? 999999998 : 20000)), 1 + random.nextInt(365));
				out.println(d.toEpochDay() + " " + date(d) + " " + d.getDayOfYear() + " " + d.getDayOfWeek().getValue() % 7);
			}
		}

		// A date, months and days to add, the sums with LDOM and NDONM, whether the month was too short,
		//	a later date, whether the day is missing from the month reached, and the months and days between the dates
		try (PrintWriter out = open(args[0], "sums.txt")) {
			GregorianCalendar lenient = changingAt(Long.MIN_VALUE);
			for (int i = 0; i < 150000; i++) {
				LocalDate d = LocalDate.of(2100 + random.nextInt(2000), 1 + random.nextInt(12), 1);
				d = d.withDayOfMonth(random.nextInt(3) == 0 ? d.lengthOfMonth() : 1 + random.nextInt(d.lengthOfMonth()));
				int sign = random.nextBoolean() ? 1 : -1;
				int months = sign * random.nextInt(i % 2 == 0 ? 30 : 4000), days = sign * random.nextInt(i % 3 == 0 ? 40 : 20000);
				// Subtracting is the reverse of adding, so the days are first
				LocalDate from = sign < 0 ? d.plusDays(days) : d;
				long after = sign < 0 ? 0 : days;
				LocalDate sum = from.plusMonths(months);
				lenient.clear();
				lenient.set(from.getYear(), from.getMonthValue() - 1 + months, from.getDayOfMonth());
				LocalDate continued = LocalDate.ofEpochDay(Math.floorDiv(lenient.getTimeInMillis(), DAY));
				LocalDate end = d.plusDays(random.nextInt(200000));
				Period between = Period.between(d, end);
				out.println(date(d) + " " + months + " " + days + " " + date(sum.plusDays(after)) + " " + date(continued.plusDays(after)) + " " +
					(sum.getDayOfMonth() != from.getDayOfMonth() ? 1 : 0) + " " + date(end) + " " +
					(d.plusMonths(between.toTotalMonths()).getDayOfMonth() != d.getDayOfMonth() ? 1 : 0) + " " + between.toTotalMonths() + " " + between.getDays());
			}
		}
	}
}

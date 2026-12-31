// Write the offsets and daylight saving of the zones that Joda-Time compiled, for daylight.py to compare.
//   java -cp JODA-TIME AND CLASSES Daylight FOLDER OF COMPILED ZONES, OUTPUT FILE
import java.io.*;
import org.joda.time.DateTimeZone;
import org.joda.time.tz.ZoneInfoProvider;

public class Daylight {
	public static void main(String[] args) throws IOException {
		ZoneInfoProvider zones = new ZoneInfoProvider(new File(args[0]));
		try (PrintWriter out = new PrintWriter(new BufferedWriter(new FileWriter(args[1])))) {
			for (String name : zones.getAvailableIDs()) {
				DateTimeZone zone = zones.getZone(name);
				long t = -12000000000000L, next; // 1589
				while ((next = zone.nextTransition(t)) != t && next < 5000000000000L) { // 2128
					for (long at : new long[] { next - 2000, next + 2000, next + 86400000 })
						out.println(name + " " + Math.floorDiv(at, 1000L) + " " + Math.round(zone.getOffset(at) / 1000.) + " " +
							(zone.getOffset(at) - zone.getStandardOffset(at)) / 60000);
					t = next;
				}
			}
		}
	}
}

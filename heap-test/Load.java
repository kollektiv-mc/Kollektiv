import java.nio.file.*;
import java.util.concurrent.ThreadLocalRandom;

/** Stands in for a server: a small live set while idle, a big one plus constant garbage while busy. */
public class Load {
    public static void main(String[] a) throws Exception {
        Path flag = Path.of(a[0]);
        byte[][] live = new byte[0][];
        boolean was = false;
        long n = 0;
        while (true) {
            boolean busy = Files.exists(flag);
            if (busy != was) { live = new byte[(busy ? 2500 : 400) * 16][]; was = busy; }
            for (int i = 0; i < (busy ? 1600 : 4); i++) {
                byte[] b = new byte[65536];
                b[(int) (n++ % 65536)] = 1;
                if (live.length > 0) live[ThreadLocalRandom.current().nextInt(live.length)] = b;
            }
            Thread.sleep(100);
        }
    }
}

import android.content.Context;
import android.hardware.*;
import android.location.*;
import android.media.*;
import android.os.*;
import java.util.*;

/** Hardware test run as root with app_process: HwTest sensors | gps SECONDS | audio. Stores no audio and prints no position. */
public class HwTest {
    static Context ctx;

    public static void main(String[] a) throws Exception {
        Looper.prepareMainLooper();
        Class<?> at = Class.forName("android.app.ActivityThread");
        ctx = (Context) at.getMethod("getSystemContext").invoke(at.getMethod("systemMain").invoke(null));
        switch (a[0]) {
            case "sensors": sensors(); break;
            case "gps": gps(Integer.parseInt(a[1])); break;
            case "audio": audio(); break;
        }
        System.exit(0);
    }

    /** Handles callbacks on this thread for ms milliseconds. */
    static void loop(long ms) {
        new Handler(Looper.getMainLooper()).postDelayed(() -> { throw new Done(); }, ms);
        try { Looper.loop(); } catch (Done d) { }
    }
    static class Done extends RuntimeException { }

    static void sensors() {
        SensorManager sm = (SensorManager) ctx.getSystemService(Context.SENSOR_SERVICE);
        for (Sensor s : sm.getSensorList(Sensor.TYPE_ALL)) {
            int[] n = {0}; float[][] last = {null}; double[] t = {0, 0};
            SensorEventListener l = new SensorEventListener() {
                public void onSensorChanged(SensorEvent e) { if (n[0]++ == 0) t[0] = e.timestamp; t[1] = e.timestamp; last[0] = e.values.clone(); }
                public void onAccuracyChanged(Sensor x, int y) { }
            };
            boolean ok = s.getReportingMode() == Sensor.REPORTING_MODE_ONE_SHOT || sm.registerListener(l, s, SensorManager.SENSOR_DELAY_GAME);
            loop(1500); sm.unregisterListener(l);
            String mode = new String[] {"continuous", "on-change", "one-shot", "special"}[s.getReportingMode()];
            System.out.println((ok ? "" : "NOT STARTED ") + s.getName() + " | " + s.getStringType().replace("android.sensor.", "") + " | " + mode + " | events=" + n[0]
                + (n[0] > 1 ? " rate=" + Math.round((n[0] - 1) / ((t[1] - t[0]) / 1e9)) + "Hz" : "") + " last=" + Arrays.toString(last[0]));
        }
    }

    static void gps(int seconds) throws Exception {
        LocationManager lm = (LocationManager) ctx.getSystemService(Context.LOCATION_SERVICE);
        int[] best = {0, 0, 0}; float[] snr = {0};
        LocationListener ll = new LocationListener() {
            public void onLocationChanged(Location l) { best[2]++; System.out.println("position fix, accuracy " + l.getAccuracy() + " m"); }
            public void onStatusChanged(String p, int s, Bundle b) { }
            public void onProviderEnabled(String p) { }
            public void onProviderDisabled(String p) { System.out.println("GPS is turned off"); }
        };
        lm.registerGnssStatusCallback(new GnssStatus.Callback() {
            public void onStarted() { System.out.println("GPS engine started"); }
            public void onSatelliteStatusChanged(GnssStatus g) {
                int used = 0, heard = 0;
                for (int i = 0; i < g.getSatelliteCount(); i++) { if (g.getCn0DbHz(i) > 0) heard++; if (g.usedInFix(i)) used++; snr[0] = Math.max(snr[0], g.getCn0DbHz(i)); }
                best[0] = Math.max(best[0], heard); best[1] = Math.max(best[1], used);
            }
        });
        lm.requestLocationUpdates(LocationManager.GPS_PROVIDER, 1000, 0, ll, Looper.getMainLooper());
        loop(seconds * 1000L);
        System.out.println("satellites heard=" + best[0] + " used=" + best[1] + " strongest=" + snr[0] + " dB-Hz, position fixes=" + best[2]);
    }

    /** Loudness of the 1 kHz tone and of everything, from the microphone, with and without a tone on the speaker. */
    static void audio() throws Exception {
        int rate = 48000, n = rate;
        short[] tone = new short[n], buf = new short[n];
        for (int i = 0; i < n; i++) tone[i] = (short) (12000 * Math.sin(2 * Math.PI * 1000 * i / rate));
        AudioRecord r = new AudioRecord(MediaRecorder.AudioSource.MIC, rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, n * 2);
        AudioTrack p = new AudioTrack(AudioManager.STREAM_MUSIC, rate, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT, n * 2, AudioTrack.MODE_STATIC);
        p.write(tone, 0, n); r.startRecording(); read(r, buf);
        for (String when : new String[] {"silence", "tone"}) {
            if (when.equals("tone")) { p.play(); r.read(new short[rate / 4], 0, rate / 4); }
            int got = when.equals("tone") ? r.read(buf, 0, n / 2) : read(r, buf);
            double s = 0, c = 0, all = 0;
            for (int i = 0; i < got; i++) { double w = 2 * Math.PI * 1000 * i / rate; s += buf[i] * Math.sin(w); c += buf[i] * Math.cos(w); all += (double) buf[i] * buf[i]; }
            System.out.printf("%s: samples=%d loudness=%.1f tone1kHz=%.1f%n", when, got, Math.sqrt(all / got), 2 * Math.hypot(s, c) / got);
        }
        p.stop(); r.stop(); r.release(); p.release();
    }
    static int read(AudioRecord r, short[] b) { return r.read(b, 0, b.length); }
}

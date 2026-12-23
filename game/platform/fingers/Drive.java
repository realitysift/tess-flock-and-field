package uk.ajlabs.fieldschecks;

import android.app.Activity;
import android.app.Instrumentation;
import android.app.UiAutomation;
import android.os.Bundle;
import android.os.SystemClock;
import android.view.InputDevice;
import android.view.MotionEvent;
import android.view.accessibility.AccessibilityNodeInfo;

/** Fixed 1280x720 gesture on the offline Fields test emulator, after cold Continue.
 * No app internals, save access, network permission or external instructions. */
public final class Drive extends Instrumentation {
    private UiAutomation ui;
    private long start;
    private final float[] x = {180, 792, 1000};
    private final float[] y = {540, 300, 596};

    @Override public void onCreate(Bundle args) {
        super.onCreate(args);
        start();
    }

    private void checkField() {
        AccessibilityNodeInfo root = ui.getRootInActiveWindow();
        if (root == null || !"uk.ajlabs.tess.daytest".contentEquals(String.valueOf(root.getPackageName())))
            throw new IllegalStateException("Fields lost focus");
    }

    private void send(int action, int... ids) {
        MotionEvent.PointerProperties[] props = new MotionEvent.PointerProperties[ids.length];
        MotionEvent.PointerCoords[] points = new MotionEvent.PointerCoords[ids.length];
        for (int i = 0; i < ids.length; ++i) {
            int id = ids[i];
            props[i] = new MotionEvent.PointerProperties();
            props[i].id = id;
            props[i].toolType = MotionEvent.TOOL_TYPE_FINGER;
            points[i] = new MotionEvent.PointerCoords();
            points[i].x = x[id];
            points[i].y = y[id];
            points[i].pressure = 1;
            points[i].size = .05f;
        }
        MotionEvent event = MotionEvent.obtain(start, SystemClock.uptimeMillis(),
                action, ids.length, props, points, 0, 0, 1f, 1f, 0, 0,
                InputDevice.SOURCE_TOUCHSCREEN, 0);
        try {
            if (!ui.injectInputEvent(event, true)) throw new IllegalStateException("Touch rejected");
        } finally {
            event.recycle();
        }
    }

    // Keep real movement through each hold. Android can resample a
    // large jump and discard later identical MOVE coordinates. Alternate
    // one pixel around the target without changing the expected band.
    private void hold(int... ids) {
        float target = y[0];
        for (int i = 0; i < 24; i++) {
            SystemClock.sleep(125);
            y[0] = target + ((i & 1) == 0 ? 1 : 0);
            send(MotionEvent.ACTION_MOVE, ids);
        }
    }

    @Override public void onStart() {
        Bundle report = new Bundle();
        try {
            ui = getUiAutomation();
            SystemClock.sleep(900);
            checkField();
            start = SystemClock.uptimeMillis();
            int shift = MotionEvent.ACTION_POINTER_INDEX_SHIFT;
            send(MotionEvent.ACTION_DOWN, 0);
            SystemClock.sleep(250);
            y[0] = 500;
            send(MotionEvent.ACTION_MOVE, 0);
            send(MotionEvent.ACTION_POINTER_DOWN | (1 << shift), 0, 1);
            hold(0, 1);
            checkField();
            send(MotionEvent.ACTION_POINTER_DOWN | (2 << shift), 0, 1, 2);
            y[0] = 456;
            for (int i = 0; i < 8; ++i) {
                x[1] += 26;
                send(MotionEvent.ACTION_MOVE, 0, 1, 2);
                SystemClock.sleep(150);
            }
            hold(0, 1, 2);
            checkField();
            // Lift the middle pointer first. Sprint must stay owned by ID 2.
            send(MotionEvent.ACTION_POINTER_UP | (1 << shift), 0, 1, 2);
            hold(0, 2);
            send(MotionEvent.ACTION_POINTER_UP | (1 << shift), 0, 2);
            // Ease from full travel back to a walk after lifting sprint.
            for (int step = 1; step <= 11; ++step) {
                SystemClock.sleep(85);
                y[0] = 456 + 4 * step;
                send(MotionEvent.ACTION_MOVE, 0);
            }
            hold(0);
            send(MotionEvent.ACTION_UP, 0);
            SystemClock.sleep(1600);
            checkField();
            report.putString("fields_gesture", "complete");
            finish(Activity.RESULT_OK, report);
        } catch (RuntimeException e) {
            report.putString("fields_error", e.toString());
            finish(Activity.RESULT_CANCELED, report);
        }
    }
}

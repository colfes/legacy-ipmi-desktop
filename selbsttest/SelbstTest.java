import javax.swing.*;
import java.awt.*;
import java.io.*;

/** Mini-App fuer den Selbsttest: zeigt ein Fenster und schreibt eine Markerdatei.
 *  Das Schreiben in /tmp klappt nur, wenn Java Web Start die (SHA1-)Signatur
 *  akzeptiert und der App "all-permissions" gibt - genau wie beim Supermicro-iKVM. */
public class SelbstTest {
    public static void main(String[] args) throws Exception {
        String info = "Java " + System.getProperty("java.version") + " / " + System.getProperty("java.vendor");
        try (Writer w = new FileWriter("/tmp/jnlp-selbsttest-ok")) {
            w.write("OK " + info + "\n");
        }
        System.out.println("SELBSTTEST OK: " + info);
        SwingUtilities.invokeLater(() -> {
            JFrame f = new JFrame("JNLP-Selbsttest");
            JLabel l = new JLabel("<html><h2>Java Web Start funktioniert</h2>" + info
                    + "<br>Signierte App mit vollen Rechten gestartet.</html>", SwingConstants.CENTER);
            l.setBorder(BorderFactory.createEmptyBorder(20, 20, 20, 20));
            f.add(l);
            f.setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
            f.pack();
            f.setLocationRelativeTo(null);
            f.setVisible(true);
        });
    }
}

import com.example.picencrypt.utils.*;
import com.example.picencrypt.utils.ImageScramble.Image;
import com.example.picencrypt.utils.ImageScramble.ProcessType;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.file.Files;
import java.nio.file.Paths;

/**
 * 参考实现 CLI：直接调用 PicEncrypt 原始的 Java 类，用于和 Swift 移植版做逐字节对比。
 *
 * raw 文件格式（小端）：width(u32) height(u32) 后接 width*height 个 4 字节像素。
 * 用法： java Harness <method> <key> <enc|dec> <in.raw> <out.raw>
 */
public class Harness {
    public static void main(String[] args) throws Exception {
        if (args.length < 5) {
            System.err.println("usage: Harness <method> <key> <enc|dec> <in.raw> <out.raw>");
            System.exit(2);
        }
        String method = args[0];
        String key = args[1];
        String dir = args[2];

        byte[] raw = Files.readAllBytes(Paths.get(args[3]));
        ByteBuffer bb = ByteBuffer.wrap(raw).order(ByteOrder.LITTLE_ENDIAN);
        int width = bb.getInt();
        int height = bb.getInt();
        int count = width * height;
        int[] pixels = new int[count];
        for (int i = 0; i < count; i++) {
            pixels[i] = bb.getInt();
        }

        Image img = new Image(pixels, width, height);
        ImageScramble scramble;
        switch (method) {
            case "tomato":
                scramble = new TomatoScramble(img, Double.parseDouble(key));
                break;
            case "block":
                scramble = new BlockScramble(img, key);
                break;
            case "rowPixel":
                scramble = new RowPixelScramble(img, key);
                break;
            case "perPixel":
                scramble = new PerPixelScramble(img, key);
                break;
            case "picEncryptRow":
                scramble = new PicEncryptRowScramble(img, Double.parseDouble(key));
                break;
            case "picEncryptRowColumn":
                scramble = new PicEncryptRowColumnScramble(img, Double.parseDouble(key));
                break;
            default:
                throw new IllegalArgumentException("unknown method: " + method);
        }

        Image out = scramble.process(dir.equals("enc") ? ProcessType.ENCRYPT : ProcessType.DECRYPT);
        ByteBuffer ob = ByteBuffer.allocate(8 + out.getPixels().length * 4).order(ByteOrder.LITTLE_ENDIAN);
        ob.putInt(out.getWidth());
        ob.putInt(out.getHeight());
        for (int p : out.getPixels()) {
            ob.putInt(p);
        }
        Files.write(Paths.get(args[4]), ob.array());
    }
}

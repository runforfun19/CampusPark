"""Optional local image reader. Only accepts a cropped plate or a ticket QR."""
import re
import sys
from PIL import Image, ImageOps


def read(mode, path):
    with Image.open(path) as source:
        if source.width * source.height > 20000000:
            return ""
        im = ImageOps.exif_transpose(source).convert("RGB")
    im.thumbnail((1800, 1800))
    if mode == "qr":
        import zxingcpp
        ids = {r.text for r in zxingcpp.read_barcodes(im, formats=zxingcpp.BarcodeFormat.QRCode)
               if re.fullmatch(r"T[0-9]{3,16}", r.text)}
        return ids.pop() if len(ids) == 1 else ""

    import numpy as np
    from rapidocr_onnxruntime import RapidOCR
    if im.width < 600:
        im = im.resize((600, max(1, int(im.height * 600 / im.width)))) if im.width >= im.height else im
    engine = RapidOCR(intra_op_num_threads=2, inter_op_num_threads=1)
    results, _ = engine(np.array(im)[:, :, ::-1].copy())
    if not results or any(float(row[2]) < .65 for row in results):
        return ""
    plate = re.sub(r"[^A-Z0-9]", "", "".join(row[1] for row in results).upper())
    return plate if re.fullmatch(r"[A-Z]{1,5}[0-9]{1,5}[A-Z]{0,2}", plate) else ""


if __name__ == "__main__":
    print(read(sys.argv[1], sys.argv[2]))

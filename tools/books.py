"""Create original Kindle test documents. Requires Pillow and calibre's ebook-convert."""
from html import escape
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FONTS = ROOT / 'kindleui.koplugin/assets/fonts'
BOOKS = [
    ('潮汐手记', '林溪', 600), ('NIGHT TRAIN', 'Ada Park', 520),
    ('一座城市的光与影：沿江而行的十二个清晨和漫长的夏日', '陆晨', 640),
    ('FIELD NOTES', 'Mira Webb', 770), ('山间来信', '周岚', 540),
    ('THE ISLAND', 'Paul Marsh', 600), ('冬日厨房', '许白', 540),
    ('THE MOON', 'Jean Lane', 600), ('旧日航线', '林溪', 620),
    ('Under Glass', 'Ada Park', 620), ('纸上行舟', '叶舟', 580),
    ('Morning Walk', 'John Hale', 600),
]

def make_book(i, title, author, width, tmp, dest):
    dark = i % 3 == 1
    paper, ink = (36, 240) if dark else (241, 20)
    language = 'en' if title.isascii() else 'zh'
    cover = Image.new('L', (width, 900), paper)
    pen = ImageDraw.Draw(cover)
    font = 'Bookerly-Regular.ttf' if language == 'en' else 'STHeitiMedium.ttf'
    def label(text, y, size):
        face = ImageFont.truetype(str(FONTS / font), size)
        pen.text((width // 2, y), text, ink, font=face, anchor='mm')
    label(title.split('：')[0], 125, min(80, int(width * 1.38 / len(title.split('：')[0]))))
    label(author, 800, 38)
    pen.ellipse((width//2-165, 265, width//2+165, 595), fill=ink)
    for j in range(12):
        y = 400 + 20*j
        pen.polygon([(0, y+60), (width, y-i*7), (width, y-i*7+10), (0, y+70)], fill=paper)
        pen.line((20, y+85, width-20, y+100+i*4), fill=ink, width=3)
    cover.save(tmp/'cover.jpg', quality=95)
    body = '<html><head><meta charset="utf-8"></head><body>'
    for chapter in range(1, 13):
        body += f'<h1>{escape(title)} · {chapter}</h1>'
        line = ('At dawn the ferry crossed the still water. A small flock of birds rose from the reeds. '
                if language == 'en' else '天刚亮，渡船就离开了码头。沿岸的芦苇丛里，飞起一群白色的小鸟。')
        body += ('<p>' + line * 5 + '</p>') * 8
    (tmp/'book.html').write_text(body + '</body></html>', encoding='utf8')
    run(['ebook-convert', 'book.html', str(dest / f'{i:02}.mobi'),
         '--title', title, '--authors', author, '--language', language, '--input-encoding', 'utf8',
         '--cover', 'cover.jpg', '--mobi-file-type', 'old'], cwd=tmp, check=True, stdout=-3)

if __name__ == '__main__':
    dest = ROOT / 'fixtures'
    dest.mkdir(exist_ok=True)
    for i, book in enumerate(BOOKS, 1):
        with TemporaryDirectory() as tmp:
            make_book(i, *book, Path(tmp), dest)
    (dest / 'Notes.txt').write_text('无封面测试\n' + '江上月明。\n' * 160, encoding='utf8')

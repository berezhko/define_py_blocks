import openpyxl
import os

def xlsx_to_dat(xlsx_path):
    wb = openpyxl.load_workbook(xlsx_path, data_only=True)
    
    # --- Geometry ---
    ws_geom = wb['Geometry']
    frame_w = ws_geom['A2'].value
    frame_h = ws_geom['B2'].value

    lines = [f"FRAME {frame_w} {frame_h}"]

    # --- Contacts ---
    ws_cont = wb['Contacts']
    # Пропускаем заголовок, читаем со 2-й строки
    for row in ws_cont.iter_rows(min_row=2, values_only=True):
        if row[0] is None:
            continue
        contact = str(row[0])   # Контакт (может быть числом или текстом, приводим к строке)
        x = float(row[1]) if row[1] is not None else 0.0
        y = float(row[2]) if row[2] is not None else 0.0
        lines.append(f'CONTACT "{contact}" {x} {y}')

    # Сохраняем .dat
    dat_path = os.path.splitext(xlsx_path)[0] + ".dat"
    with open(dat_path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))
    print(f"Создан {dat_path}")

if __name__ == '__main__':
    # Обрабатываем все XLSX в текущей папке
    for f in os.listdir('.'):
        if f.lower().endswith('.xlsx'):
            xlsx_to_dat(f)

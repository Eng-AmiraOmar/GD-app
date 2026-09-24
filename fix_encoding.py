import os

def fix_file(filepath):
    content = None
    original_encoding = 'utf-8'
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
    except UnicodeDecodeError:
        try:
            with open(filepath, 'r', encoding='utf-16le') as f:
                content = f.read()
                original_encoding = 'utf-16le'
        except Exception as e:
            print(f"Cannot read {filepath}: {e}")
            return
            
    if content is None:
        return

    # Check if there is cp1252 mojibake
    needs_mojibake_fix = False
    if 'Ø' in content or 'Ù' in content:
        try:
            content = content.encode('cp1252').decode('utf-8')
            needs_mojibake_fix = True
        except Exception as e:
            # Maybe some characters aren't valid cp1252, skip mojibake fix
            pass

    # Save as utf-8
    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)
        
    if needs_mojibake_fix:
        print(f"Fixed Mojibake and saved as UTF-8: {filepath}")
    elif original_encoding != 'utf-8':
        print(f"Converted from {original_encoding} to UTF-8: {filepath}")

def main():
    for root, dirs, files in os.walk('lib'):
        for file in files:
            if file.endswith('.dart'):
                fix_file(os.path.join(root, file))

if __name__ == '__main__':
    main()

import os

def fix_file(filepath):
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
    except Exception as e:
        print(f"Read error {filepath}: {e}")
        return
        
    if 'Ø' not in content and 'Ù' not in content:
        return
        
    print(f"Found corrupted file: {filepath}")
    
    # Try to fix by encoding to cp1252 and decoding as utf-8
    try:
        # Ignore characters that can't be mapped
        raw_bytes = content.encode('cp1252', errors='ignore')
        fixed = raw_bytes.decode('utf-8', errors='ignore')
        
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(fixed)
        print(f"Successfully fixed: {filepath}")
    except Exception as e:
        print(f"Failed to fix {filepath}: {e}")

print("Starting fix process...")
for root, dirs, files in os.walk('lib'):
    for file in files:
        if file.endswith('.dart'):
            fix_file(os.path.join(root, file))
print("Done!")

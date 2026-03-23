# conftest.py — общие настройки pytest
# Добавляет корень проекта в sys.path, чтобы импорт app и db работал корректно

import sys
import os

# Добавляем корень проекта в путь Python
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

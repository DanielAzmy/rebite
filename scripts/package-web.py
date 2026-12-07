"""Package only Flutter web output into the Docker build context."""
from pathlib import Path
import shutil
root = Path(__file__).resolve().parent.parent
source = root / "build/web"
assert (source / "index.html").is_file(), "Run flutter build web first"
destination = root / "backend/public"
# Replace only this generated release directory; no application data belongs here.
if destination.exists():
    shutil.rmtree(destination)
shutil.copytree(source, destination, ignore=shutil.ignore_patterns(".DS_Store", "*.map"))
print(f"Packaged dashboard: {destination}")

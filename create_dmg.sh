#!/bin/bash
set -e

# Configuration
APP_NAME="AppStorePreview"

# --- Notarization Credentials ---
# Load credentials from .env.sh if it exists.
# Create a .env.sh file with: export APPLE_ID="...", etc.
if [ -f ".env.sh" ]; then
    source .env.sh
fi

# Fallback to environment variables if not loaded from .env.sh
APPLE_ID="${APPLE_ID:-}"
TEAM_ID="${TEAM_ID:-}" 
NOTARY_PASSWORD="${NOTARY_PASSWORD:-}"
DMG_NAME="${APP_NAME}.dmg"
ARCHIVE_PATH=".build/${APP_NAME}.xcarchive"
EXPORT_PATH=".build/Exported"
SRC_FOLDER="${EXPORT_PATH}/${APP_NAME}.app"
STAGING_DIR="dmg_staging"

# Check for required credentials
if [[ -z "$APPLE_ID" || -z "$TEAM_ID" || -z "$NOTARY_PASSWORD" ]]; then
    echo "Warning: Notarization credentials missing (APPLE_ID, TEAM_ID, or NOTARY_PASSWORD)."
    echo "To auto-notarize, copy .env.sh.example to .env.sh and fill in your credentials."
    # We don't exit here, because create-dmg can still run without notarization.
fi

# Check if create-dmg is installed
if ! command -v create-dmg &> /dev/null; then
    echo "Error: create-dmg is not installed."
    echo "Please install it first using Homebrew:"
    echo "brew install create-dmg"
    exit 1
fi

echo "Cleaning up..."
rm -f "${DMG_NAME}"
rm -rf "${STAGING_DIR}"
rm -rf ".build"

echo "Building and Archiving application..."
# 1. Archive the project
# We use a local derivedDataPath to keep build artifacts out of the system's DerivedData folder.
xcodebuild -project "${APP_NAME}.xcodeproj" \
           -scheme "${APP_NAME}" \
           -configuration Release \
           -destination "generic/platform=macOS" \
           -derivedDataPath ./.build/DerivedData \
           clean archive -archivePath "${ARCHIVE_PATH}"

# 2. Generate ExportOptions.plist for Developer ID distribution
cat <<EOF > ExportOptions.plist
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>teamID</key>
    <string>${TEAM_ID}</string>
</dict>
</plist>
EOF

echo "Exporting application..."
# 3. Export the archive
xcodebuild -exportArchive \
           -archivePath "${ARCHIVE_PATH}" \
           -exportOptionsPlist ExportOptions.plist \
           -exportPath "${EXPORT_PATH}"

echo "Preparing staging directory..."
mkdir -p "${STAGING_DIR}"
cp -R "${SRC_FOLDER}" "${STAGING_DIR}/"

echo "Creating DMG using create-dmg..."
# Customize with background or icons if needed.
create-dmg \
  --volname "${APP_NAME} Installer" \
  --window-pos 200 120 \
  --window-size 600 400 \
  --icon-size 100 \
  --icon "${APP_NAME}.app" 150 190 \
  --hide-extension "${APP_NAME}.app" \
  --app-drop-link 450 190 \
  "${DMG_NAME}" \
  "${STAGING_DIR}/"

echo "Cleaning up staging directory and temp build files..."
rm -rf "${STAGING_DIR}" ExportOptions.plist

if [[ -n "$APPLE_ID" && -n "$TEAM_ID" && -n "$NOTARY_PASSWORD" ]]; then
    echo "========================================="
    echo "Starting automated Notarization..."
    echo "Submitting ${DMG_NAME} to Apple..."
    
    xcrun notarytool submit "${DMG_NAME}" \
        --apple-id "${APPLE_ID}" \
        --password "${NOTARY_PASSWORD}" \
        --team-id "${TEAM_ID}" \
        --wait

    echo "Stapling notarization ticket to ${DMG_NAME}..."
    xcrun stapler staple "${DMG_NAME}"
    
    echo "========================================="
    echo "Done! Created and Notarized ${DMG_NAME} successfully."
else
    echo "========================================="
    echo "Notarization skipped."
    echo "To auto-notarize, copy .env.sh.example to .env.sh and fill in your credentials."
    echo "Done! Created un-notarized ${DMG_NAME}."
fi

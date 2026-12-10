#!/bin/sh
# Re-extracts the strings and rebuilds the Italian translation into the package.
# Run from anywhere: sh translate/build.sh
set -e
cd "$(dirname "$0")/.."
find contents -name "*.qml" -o -name "*.js" | sort > translate/files.txt
xgettext --from-code=UTF-8 -C --kde -ci18n -ki18n:1 -ki18nc:1c,2 -ki18np:1,2 -ki18ncp:1c,2,3 \
    -kxi18n:1 -kxi18nc:1c,2 --no-wrap --no-location -L JavaScript \
    -f translate/files.txt -o translate/template.pot
rm translate/files.txt
python3 translate/make_it.py
mkdir -p contents/locale/it/LC_MESSAGES
msgfmt --check -o contents/locale/it/LC_MESSAGES/plasma_applet_org.moissanite.blackbird.hud.mo translate/it.po
echo "Built contents/locale/it/LC_MESSAGES/plasma_applet_org.moissanite.blackbird.hud.mo"

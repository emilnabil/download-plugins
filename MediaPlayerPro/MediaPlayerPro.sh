#!/bin/sh
###wget --no-check-certificate -O - https://github.com/emilnabil/download-plugins/raw/refs/heads/main/MediaPlayerPro/MediaPlayerPro.sh | /bin/sh
###################

echo "install MediaPlayerPro"
sleep 2

cd /tmp || exit 1

rm -f /tmp/MediaPlayerPro.tar.gz

curl -k -L --fail -o /tmp/MediaPlayerPro.tar.gz "https://github.com/emilnabil/download-plugins/raw/refs/heads/main/MediaPlayerPro/MediaPlayerPro.tar.gz"

if [ $? -ne 0 ] || [ ! -s /tmp/MediaPlayerPro.tar.gz ]; then
    echo "ERROR: Download failed!"
    rm -f /tmp/MediaPlayerPro.tar.gz
    exit 1
fi

sleep 1
echo "installing ...."

cd /tmp || exit 1

if tar -xzf MediaPlayerPro.tar.gz -C /; then
    echo ""
    echo "OK"
else
    echo "ERROR: Extraction failed!"
    rm -f /tmp/MediaPlayerPro.tar.gz
    exit 1
fi

sleep 1
cd / || cd
rm -f /tmp/MediaPlayerPro.tar.gz

echo " UPLOADED BY EMIL_NABIL"
sleep 4
echo ""
echo ""
exit 0







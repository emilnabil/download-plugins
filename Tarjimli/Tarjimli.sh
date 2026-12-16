#!/bin/sh
###wget --no-check-certificate -O - https://github.com/emilnabil/download-plugins/raw/refs/heads/main/Tarjimli/Tarjimli.sh | /bin/sh
###################

echo "install Tarjimli"
sleep 2

cd /tmp || exit 1

rm -f /tmp/Tarjimli.tar.gz

curl -k -L --fail -o /tmp/Tarjimli.tar.gz "https://github.com/emilnabil/download-plugins/raw/refs/heads/main/Tarjimli/Tarjimli.tar.gz"

if [ $? -ne 0 ] || [ ! -s /tmp/Tarjimli.tar.gz ]; then
    echo "ERROR: Download failed!"
    rm -f /tmp/Tarjimli.tar.gz
    exit 1
fi

sleep 1
echo "installing ...."

cd /tmp || exit 1

if tar -xzf Tarjimli.tar.gz -C /; then
    echo ""
    echo "OK"
else
    echo "ERROR: Extraction failed!"
    rm -f /tmp/Tarjimli.tar.gz
    exit 1
fi

sleep 1
cd / || cd
rm -f /tmp/Tarjimli.tar.gz

echo " UPLOADED BY EMIL_NABIL"
sleep 4
echo ""
echo ""
exit 0








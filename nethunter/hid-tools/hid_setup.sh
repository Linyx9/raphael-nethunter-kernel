#!/system/bin/sh
# raphael HID keyboard gadget setup (adb + HID composite)
# Telefonu USB ilə hədəfə qoşandan SONRA işlət (Android qoşulanda gadget-i sıfırlayır).
G=/config/usb_gadget/g1
UDC=$(cat $G/UDC 2>/dev/null); [ -z "$UDC" ] && UDC=$(ls /sys/class/udc | head -1)
echo "UDC=$UDC"
echo "" > $G/UDC
if [ ! -d $G/functions/hid.0 ]; then
  mkdir $G/functions/hid.0
  echo 1 > $G/functions/hid.0/protocol
  echo 1 > $G/functions/hid.0/subclass
  echo 8 > $G/functions/hid.0/report_length
  printf '\x05\x01\x09\x06\xa1\x01\x05\x07\x19\xe0\x29\xe7\x15\x00\x25\x01\x75\x01\x95\x08\x81\x02\x95\x01\x75\x08\x81\x03\x95\x05\x75\x01\x05\x08\x19\x01\x29\x05\x91\x02\x95\x01\x75\x03\x91\x03\x95\x06\x75\x08\x15\x00\x25\x65\x05\x07\x19\x00\x29\x65\x81\x00\xc0' > $G/functions/hid.0/report_desc
fi
[ -e $G/configs/b.1/hid.0 ] || ln -s $G/functions/hid.0 $G/configs/b.1/hid.0
echo "$UDC" > $G/UDC
echo "bind rc=$?"; ls -l /dev/hidg* 2>&1

Linyx-NH HID attack alətləri (raphael / K20 Pro)
================================================
Telefonu USB ilə hədəf kompüterə qoşandan SONRA, Kali/su-da:
  sh hid_setup.sh              # /dev/hidg0 yaradır (hər qoşulmadan sonra 1 dəfə)
  python3 hid_type.py "metn"   # mətn yazır
  python3 hid_type.py --key ENTER
  python3 hid_type.py --combo GUI r
hid-type        = rahat wrapper (hid_type.py + setup)
LinyxLinuxTest  = NetHunter DuckHunter üçün test ducky skripti

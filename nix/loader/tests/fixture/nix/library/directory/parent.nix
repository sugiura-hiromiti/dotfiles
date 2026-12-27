# entry の上の directory を指す、directory の entry の file。
# entry のコピーにあるのは、entry の directory だけなので、
# その上の directory は store になる。
{
  library.directory.parent = toString ../.;
}

# A file entry that names its own directory. The copy of the entry holds only
# the file, so its directory is the store.
{
  library.file.here = toString ./.;
}

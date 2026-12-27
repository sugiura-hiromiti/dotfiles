# mpv で開く MIME type を、`dotfiles.features.file-associations.handlers` の
# 種類ごとに並べたもの。
#
# `video` と `audio` は、mpv 0.42.0 の mpv.desktop が宣言する、
# video/* と audio/* の type。application/ogg のような application/* の
# type は、どちらの種類にも入らないので、mpv は、その既定にならない。
# これらを mpv.desktop と比べる仕組みはない。mpv の更新で、宣言する type が
# 変わったら、手で直す。
#
# それに、6 つの type を足してある。video/matroska（.mkv）、
# video/matroska-3d（.mk3d）、audio/matroska（.mka）、audio/x-m4b（.m4b）、
# audio/x-opus+ogg（.opus）、audio/x-speex+ogg（.spx）で、mpv が再生する
# file に、shared-mime-info が付ける名前。mpv.desktop は、
# これらを宣言していない。GIO は、別名と親の type をたどって mpv を
# 見つけるが、xdg-open は、そのままの名前しか引かない。
#
# mpv.desktop は、画像の type を宣言していない。`image` は、mpv が表示できると
# 確かめたもの。Program の mpv は、mimeapps.list で、これらに mpv.desktop を
# 足す。
{
  layers.programs.mpv.values.mimeTypes = {
    video = [
      "video/mpeg"
      "video/x-mpeg2"
      "video/x-mpeg3"
      "video/mp4v-es"
      "video/x-m4v"
      "video/mp4"
      "video/divx"
      "video/vnd.divx"
      "video/msvideo"
      "video/x-msvideo"
      "video/ogg"
      "video/quicktime"
      "video/vnd.rn-realvideo"
      "video/x-ms-afs"
      "video/x-ms-asf"
      "video/x-ms-wmv"
      "video/x-ms-wmx"
      "video/x-ms-wvxvideo"
      "video/x-avi"
      "video/avi"
      "video/x-flic"
      "video/fli"
      "video/x-flc"
      "video/flv"
      "video/x-flv"
      "video/x-theora"
      "video/x-theora+ogg"
      "video/x-matroska"
      "video/matroska"
      "video/matroska-3d"
      "video/mkv"
      "video/webm"
      "video/x-ogm"
      "video/x-ogm+ogg"
      "video/mp2t"
      "video/vnd.mpegurl"
      "video/3gp"
      "video/3gpp"
      "video/3gpp2"
      "video/dv"
      "video/vnd.avi"
    ];
    audio = [
      "audio/aac"
      "audio/x-aac"
      "audio/vnd.dolby.heaac.1"
      "audio/vnd.dolby.heaac.2"
      "audio/aiff"
      "audio/x-aiff"
      "audio/m4a"
      "audio/x-m4a"
      "audio/x-m4b"
      "audio/mp1"
      "audio/x-mp1"
      "audio/mp2"
      "audio/x-mp2"
      "audio/mp3"
      "audio/x-mp3"
      "audio/mpeg"
      "audio/mpeg2"
      "audio/mpeg3"
      "audio/mpegurl"
      "audio/x-mpegurl"
      "audio/mpg"
      "audio/x-mpg"
      "audio/rn-mpeg"
      "audio/musepack"
      "audio/x-musepack"
      "audio/ogg"
      "audio/scpls"
      "audio/x-scpls"
      "audio/vnd.rn-realaudio"
      "audio/wav"
      "audio/x-pn-wav"
      "audio/x-pn-windows-pcm"
      "audio/x-realaudio"
      "audio/x-pn-realaudio"
      "audio/x-ms-wma"
      "audio/x-pls"
      "audio/x-wav"
      "audio/x-ms-asf"
      "audio/x-matroska"
      "audio/matroska"
      "audio/webm"
      "audio/vorbis"
      "audio/x-vorbis"
      "audio/x-vorbis+ogg"
      "audio/x-shorten"
      "audio/x-ape"
      "audio/x-wavpack"
      "audio/x-tta"
      "audio/AMR"
      "audio/ac3"
      "audio/eac3"
      "audio/amr-wb"
      "audio/flac"
      "audio/mp4"
      "audio/x-pn-au"
      "audio/3gpp"
      "audio/3gpp2"
      "audio/dv"
      "audio/opus"
      "audio/x-opus+ogg"
      "audio/x-speex+ogg"
      "audio/vnd.dts"
      "audio/vnd.dts.hd"
      "audio/x-adpcm"
      "audio/m3u"
      "audio/vnd.wave"
    ];
    image = [
      "image/png"
      "image/jpeg"
    ];
  };
}

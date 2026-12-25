# The MIME types that open in mpv, by the category of
# dotfiles.features.file-associations.handlers.
#
# video and audio are the video/* and audio/* types that mpv.desktop of mpv
# 0.42.0 declares. Its application/* types, such as application/ogg, belong to
# neither category, so mpv does not become their default. Nothing compares the
# lists with mpv.desktop: when an update of mpv changes the types it declares,
# update the lists by hand.
#
# Six types are added to those, the names that shared-mime-info gives to files
# that mpv plays: video/matroska (.mkv), video/matroska-3d (.mk3d),
# audio/matroska (.mka), audio/x-m4b (.m4b), audio/x-opus+ogg (.opus) and
# audio/x-speex+ogg (.spx). mpv.desktop does not declare them. GIO still finds
# mpv, through aliases and parent types, but xdg-open looks up only the exact
# name.
#
# mpv.desktop declares no image types. image lists the ones that mpv was seen
# to show; the mpv Program adds mpv.desktop to them in mimeapps.list.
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

# 構成の theme に当たる flavor。対応させるのは、この file だけ。
{
  flavorOf =
    identity:
    {
      light = "latte";
      dark = "frappe";
    }
    .${identity.theme};
}

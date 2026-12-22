import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Strongly-typed references to SVG icons in `assets/svg_icons/`.
enum AppSvgIcon {
  addUser('assets/svg_icons/Add user.svg'),
  bag('assets/svg_icons/Bag.svg'),
  bell('assets/svg_icons/Bell.svg'),
  call('assets/svg_icons/Call.svg'),
  camera('assets/svg_icons/Camera.svg'),
  cartCopy('assets/svg_icons/Cart copy.svg'),
  cart('assets/svg_icons/Cart.svg'),
  edit1('assets/svg_icons/Edit 1.svg'),
  gift('assets/svg_icons/Gift.svg'),
  heart('assets/svg_icons/Heart.svg'),
  home3('assets/svg_icons/Home-3.svg'),
  image('assets/svg_icons/Image.svg'),
  infoCircle('assets/svg_icons/Info circle.svg'),
  link('assets/svg_icons/Link.svg'),
  location('assets/svg_icons/Location.svg'),
  notes('assets/svg_icons/Notes.svg'),
  sale('assets/svg_icons/Sale.svg'),
  search('assets/svg_icons/Search.svg'),
  share('assets/svg_icons/Share.svg'),
  ticketPercent('assets/svg_icons/Ticket-Percent.svg'),
  timeCircle('assets/svg_icons/Time Circle.svg'),
  user4Copy('assets/svg_icons/User-4 copy.svg'),
  user4('assets/svg_icons/User-4.svg'),
  wallet('assets/svg_icons/Wallet.svg'),
  zoomIn('assets/svg_icons/Zoom in.svg'),
  zoomOut('assets/svg_icons/Zoom out.svg'),
  globe('assets/svg_icons/globe.svg'),
  headsetMic('assets/svg_icons/headset-mic.svg'),
  iPhone('assets/svg_icons/iPhone.svg'),
  note01('assets/svg_icons/note-01.svg'),
  phone('assets/svg_icons/phone.svg'),
  power('assets/svg_icons/power.svg'),
  settings2('assets/svg_icons/settings-2.svg'),
  shield('assets/svg_icons/shield.svg'),
  star('assets/svg_icons/star.svg'),
  store('assets/svg_icons/store.svg'),
  truck('assets/svg_icons/truck.svg'),
  updatePage('assets/svg_icons/update-page.svg'),
  work1('assets/svg_icons/work-1.svg'),
  homeSelected('assets/svg_icons/home_selected.svg'),
  homeUnselected('assets/svg_icons/home_un-selected.svg'),
  navCartSelected('assets/svg_icons/nav_cart_selected.svg'),
  navCartUnselected('assets/svg_icons/nav_cart_unselected.svg'),
  navProfileSelected('assets/svg_icons/nav_profile_selected.svg'),
  navProfileUnselected('assets/svg_icons/nav_profile_unselected.svg'),
  profileOpenStore('assets/svg_icons/profile_open_store.svg'),
  openStoreIcon('assets/svg_icons/open_store_icon.svg'),
  profileLogout('assets/svg_icons/profile_logout.svg'),
  category5('assets/svg_icons/Category-5.svg'),
  category5Copy('assets/svg_icons/Category-5 copy.svg'),
  tag('assets/svg_icons/Tag.svg'),
  tagCopy('assets/svg_icons/Tag copy.svg');

  const AppSvgIcon(this.path);

  final String path;
}

/// Extension on [AppSvgIcon] to render SVG icons concisely.
extension AppSvgIconX on AppSvgIcon {
  Widget svg({
    double? size,
    double? width,
    double? height,
    Color? color,
    BoxFit fit = BoxFit.contain,
    String? semanticsLabel,
  }) {
    return SvgPicture.asset(
      path,
      width: width ?? size,
      height: height ?? size,
      fit: fit,
      semanticsLabel: semanticsLabel,
      colorFilter:
          color != null ? ColorFilter.mode(color, BlendMode.srcIn) : null,
    );
  }
}

/// Extension on [String] to render any SVG asset path as an [SvgPicture].
extension SvgAssetStringX on String {
  Widget toSvg({
    double? size,
    double? width,
    double? height,
    Color? color,
    BoxFit fit = BoxFit.contain,
    String? semanticsLabel,
  }) {
    return SvgPicture.asset(
      this,
      width: width ?? size,
      height: height ?? size,
      fit: fit,
      semanticsLabel: semanticsLabel,
      colorFilter:
          color != null ? ColorFilter.mode(color, BlendMode.srcIn) : null,
    );
  }
}

abstract class Routes {
  static const splash        = '/';
  static const login         = '/login';
  static const dashboard     = '/dashboard';

  // Si tu utilises des homes par rôle, assure-toi qu’ils existent :
  static const homeAdmin       = '/home-admin';
  static const homePromotrice  = '/home-promotrice';
  static const homeClient      = '/home-client';
  static const homeCommercial  = '/home-commercial';

  // Placeholders pour les menus
  static const appParameter  = '/parameters';
  static const projects      = '/projects';
  static const paiements     = '/paiements';
  static const tasks         = '/tasks';
  static const products      = '/products';
  static const journals      = '/journals';
  static const marketingSaleForm        = '/places';
  static const salesLinesForm = '/sales/lines/form';
  static const salesStats = '/sales/stats';


  //static const employees     = '/employees';
  static const partners          = '/partners';
  static const orders        = '/orders';
  static const support       = '/support';
  static const profile      = '/profile'; // ✅ NEW
  static const productsRecycleBin = '/products/recycle-bin';
  static const salesList = '/sales';
  static const salesForm = '/sales/form';
  static const marketingSalesStats = '/marketing-sales/stats';

}

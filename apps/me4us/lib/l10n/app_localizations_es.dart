// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get tagline => 'un poco más yo, un poco más nosotros';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get tryAgain => 'Reintentar';

  @override
  String get copyCode => 'Copiar código';

  @override
  String get continueButton => 'Continuar';

  @override
  String get save => 'Guardar';

  @override
  String get yourName => 'Tu nombre';

  @override
  String get email => 'Correo electrónico';

  @override
  String get password => 'Contraseña';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get createAccount => 'Crear cuenta';

  @override
  String get createAnAccount => 'Crear una cuenta';

  @override
  String get haveAccount => 'Ya tengo una cuenta';

  @override
  String get continueWithGoogle => 'Continuar con Google';

  @override
  String get or => 'o';

  @override
  String get authNeedEmailPassword =>
      'Ingresá tu correo y una contraseña de al menos 6 caracteres.';

  @override
  String get authCheckEmail =>
      'Revisá tu correo para confirmar la cuenta y después iniciá sesión.';

  @override
  String get authCreateFailed =>
      'No se pudo crear la cuenta. Probá con otro correo.';

  @override
  String get authSignInFailed =>
      'No se pudo iniciar sesión. Revisá tu correo y contraseña.';

  @override
  String get authGoogleFailed =>
      'No se pudo iniciar sesión con Google. Probá de nuevo.';

  @override
  String get loadAccountFailed => 'No se pudo cargar tu cuenta.';

  @override
  String get loadUnionFailed => 'No se pudo cargar tu unión.';

  @override
  String get linkUp => 'Conectarse';

  @override
  String get unionExplainer =>
      'Una unión son 2 o 3 personas, cada una con su teléfono.';

  @override
  String get startUnion => 'Crear una unión';

  @override
  String get haveCode => '¿Tenés un código?';

  @override
  String get inviteCode => 'Código de invitación';

  @override
  String get join => 'Unirme';

  @override
  String get unionReady => 'Tu unión está lista';

  @override
  String get shareCode =>
      'Compartí este código con la otra persona. Vale por 7 días.';

  @override
  String get errAlreadyInUnion => 'Ya estás en una unión.';

  @override
  String get errTooManyAttempts =>
      'Demasiados intentos. Probá de nuevo en una hora.';

  @override
  String get errInvalidCode =>
      'Ese código no es válido. Revisalo y probá de nuevo.';

  @override
  String get errGeneric => 'No funcionó. Probá de nuevo.';

  @override
  String get errConnection =>
      'Algo salió mal. Revisá tu conexión y probá de nuevo.';

  @override
  String get yourDoors => 'Tus puertas';

  @override
  String get doorsExplainer =>
      'Elegí a qué estás abierto. No se muestra nada a menos que todos en tu unión abran esa puerta, y nadie ve tus elecciones individuales. Podés cambiarlo cuando quieras.';

  @override
  String get doorKids => 'Hijos';

  @override
  String get doorKidsDesc =>
      'Calendarios y tareas para los chicos de tu unión.';

  @override
  String get doorThirdPerson => 'Una tercera persona';

  @override
  String get doorThirdPersonDesc =>
      'Incluir a un tercer miembro en lo compartido.';

  @override
  String get doorAlcohol => 'Alcohol';

  @override
  String get doorAlcoholDesc => 'Contenido que menciona bebidas alcohólicas.';

  @override
  String get doorLite => 'Diversión lite';

  @override
  String get doorLiteDesc => 'Contenido juguetón suave, apto mayores de 13.';

  @override
  String get saveFailed =>
      'No se pudo guardar. Revisá tu conexión y probá de nuevo.';

  @override
  String get yourUnion => 'Tu unión';

  @override
  String get you => 'Vos';

  @override
  String memberN(int n) {
    return 'Miembro $n';
  }

  @override
  String get startedUnion => 'Creó esta unión';

  @override
  String get inviteSomeone => 'Invitar a alguien';

  @override
  String get inviteThird => 'Invitar a una tercera persona';

  @override
  String get unionFull => 'Tu unión está completa.';

  @override
  String get inviteFailed => 'No se pudo generar un código. Probá de nuevo.';

  @override
  String get inviteFailedConnection =>
      'No se pudo generar un código. Revisá tu conexión.';

  @override
  String get openForEveryone => 'Abierto para todos';

  @override
  String get doorOpen => 'Abierta';

  @override
  String get doorClosed => 'Cerrada';

  @override
  String get changeDoors => 'Cambiar mis puertas';

  @override
  String get tabMe => 'Yo';

  @override
  String get tabUs => 'Nosotros';

  @override
  String get calendar => 'Calendario';

  @override
  String get nudges => 'Toques';

  @override
  String get reminderInHour => 'Empieza en 1 hora';

  @override
  String get reminderInDay => 'Empieza en 1 día';

  @override
  String reminderInMinutes(int n) {
    return 'Empieza en $n min';
  }

  @override
  String get phoneLanguage => 'Idioma del teléfono';

  @override
  String get forgotPassword => '¿Olvidaste la contraseña?';

  @override
  String get forgotNeedEmail =>
      'Escribí tu correo arriba y tocá \"¿Olvidaste la contraseña?\" de nuevo.';

  @override
  String get forgotSent =>
      'Si ese correo tiene una cuenta, te mandamos un enlace para cambiar la contraseña.';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String get newPasswordTitle => 'Elegí una contraseña nueva';

  @override
  String get newPassword => 'Contraseña nueva';

  @override
  String get passwordTooShort => 'Usá al menos 6 caracteres.';

  @override
  String get newPasswordFailed =>
      'No se pudo guardar la contraseña nueva. Probá de nuevo.';

  @override
  String get updateTitle => 'Hay una actualización';

  @override
  String updateBody(String version) {
    return 'La versión $version está lista. ¿Actualizar ahora?';
  }

  @override
  String get updateLater => 'Más tarde';

  @override
  String get updateNow => 'Actualizar';

  @override
  String get updateDownloading => 'Descargando la actualización…';

  @override
  String get updateFailed => 'No se pudo actualizar';

  @override
  String get updateFailedBody =>
      'No se pudo descargar o instalar la actualización. Revisá tu conexión y probá de nuevo desde Ajustes.';

  @override
  String get close => 'Cerrar';

  @override
  String versionLabel(String version) {
    return 'Versión $version';
  }

  @override
  String get settings => 'Ajustes';

  @override
  String get language => 'Idioma';

  @override
  String get appVersion => 'Versión de la app';

  @override
  String get checkForUpdates => 'Buscar actualizaciones';

  @override
  String get upToDate => 'Tenés la última versión.';

  @override
  String get updateCheckFailed =>
      'No se pudo buscar actualizaciones. Revisá tu conexión.';
}

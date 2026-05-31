import 'package:anxeb_flutter/anxeb.dart';

class GoogleAuth extends AuthProvider {
  final GoogleSignIn _google = GoogleSignIn.instance;
  bool _initialized = false;
  List<String> _scopes = const <String>[];

  GoogleAuth(Application application) : super(application);

  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      _scopes = application.settings!.auths!.google!.scopes;
      await _google.initialize(
        clientId: application.settings!.auths!.google!.clientId,
        hostedDomain: application.settings!.auths!.google!.hostedDomain,
      );
      _initialized = true;
    }
  }

  @override
  Future logout() async {
    await _google.signOut();
  }

  @override
  Future<AuthResultModel?> login({bool? silent}) async {
    try {
      await _ensureInitialized();
      GoogleSignInAccount? profileData;

      // google_sign_in 7.x splits authentication (sign-in / idToken) from
      // authorization (access token / server auth code for scopes).
      if (silent != false) {
        profileData = await _google.attemptLightweightAuthentication();
      } else {
        profileData = await _google.authenticate(scopeHint: _scopes);
      }

      if (profileData != null) {
        var authData = profileData.authentication;
        var displayNameParts = profileData.displayName!.split(' ');
        var pind = profileData.photoUrl!.lastIndexOf('=');
        var photo = pind > 0 ? profileData.photoUrl!.substring(0, pind) : profileData.photoUrl;

        var clientAuthz = await profileData.authorizationClient.authorizationForScopes(_scopes);
        var serverAuthz = await profileData.authorizationClient.authorizeServer(_scopes);

        AuthResultModel result = AuthResultModel();
        result.id = profileData.id;
        result.firstNames = displayNameParts[0];
        result.lastNames = displayNameParts.length > 1 ? displayNameParts[1] : null;
        result.email = profileData.email;
        result.photo = photo;
        result.token = authData.idToken;
        result.provider = 'google';
        result.meta = {
          'serverAuthCode': serverAuthz?.serverAuthCode,
          'accessToken': clientAuthz?.accessToken,
        };
        return result;
      }
    } catch (err) {
      rethrow;
    }
    return null;
  }
}

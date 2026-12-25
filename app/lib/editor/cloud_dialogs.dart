part of '../main.dart';

extension CloudDialogs on _DeskState {
  Future<String?> cloudMenu(String service) {
    final previous = db.prefs[service] as String?;
    return menu(
      service,
      [
        (
          'direct',
          Icons.cloud_sync_outlined,
          t('Sincronizar diretamente', 'Sync directly'),
        ),
        if (Platform.isLinux) ...[
          if (previous != null && previous != '')
            (
              'sync',
              Icons.sync,
              t('Usar pasta anterior', 'Use previous folder'),
            ),
          (
            'directory',
            Icons.folder_open,
            t('Selecionar pasta e sincronizar', 'Choose folder and sync'),
          ),
        ],
        if (service != mega && !(service == drive && Platform.isAndroid))
          (
            'advanced',
            Icons.tune,
            t('Cadastro personalizado', 'Custom registration'),
          ),
        if (service != mega ||
            megaSession ||
            db.prefs['syncService'] == service)
          (
            'forget',
            Icons.link_off,
            t('Esquecer conexão', 'Forget connection'),
          ),
      ],
      description:
          t(
            'A opção direta usa a internet e envia todos os livros e itens arquivados à conta autorizada.',
            'Direct sync connects to the internet and sends all books and archived items to the authorized account.',
          ) +
          (previous == null || previous == '' ? '' : '\n$previous'),
    );
  }

  Future<void> forgetAccount(String service) async {
    final choice = await menu(
      service,
      [('yes', Icons.link_off, t('Esquecer conexão', 'Forget connection'))],
      description: t(
        'Remove o acesso salvo neste aparelho. Os arquivos na nuvem e a biblioteca local serão mantidos. Para revogar a permissão, use a página da conta.',
        'Remove the saved connection on this device. Cloud files and your local library will be kept. Revoke app access in your account settings.',
      ),
    );
    if (!mounted || choice == null) return;
    if (service == mega) {
      await megaCall({'Op': 'forget'});
      megaSession = false;
    } else if (!(service == drive && Platform.isAndroid)) {
      await grants.forget(service);
    }
    if (db.prefs['syncService'] == service) {
      clearDestination();
    }
    prefer(service, '');
    message(
      t(
        'Conexão removida deste aparelho.',
        'Connection removed from this device.',
      ),
    );
  }

  Future<List<String>?> cloudFields(
    String service,
    String description,
    List<String> labels, {
    Set<int> hidden = const {},
    int? optional,
    String? action,
  }) {
    final values = List.filled(labels.length, '');
    final form = GlobalKey<FormState>();
    return showDialog<List<String>>(
      context: context,
      builder: (ctx) {
        void submit() {
          if (form.currentState!.validate()) Navigator.pop(ctx, values);
        }

        return panel(
          ctx,
          service,
          p,
          Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  description,
                  style: TextStyle(height: 1.45, color: p.soft),
                ),
                for (final (i, label) in labels.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: TextFormField(
                      autocorrect: false,
                      enableSuggestions: false,
                      obscureText: hidden.contains(i),
                      keyboardType: i == optional
                          ? TextInputType.number
                          : service == mega && i == 0
                          ? TextInputType.emailAddress
                          : TextInputType.text,
                      smartQuotesType: SmartQuotesType.disabled,
                      smartDashesType: SmartDashesType.disabled,
                      textInputAction: i == labels.length - 1
                          ? TextInputAction.done
                          : TextInputAction.next,
                      onFieldSubmitted: i == labels.length - 1
                          ? (_) => submit()
                          : null,
                      decoration: InputDecoration(
                        labelText: label,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          i != optional && (v ?? '').trim().isEmpty
                          ? t('Campo obrigatório', 'Required')
                          : null,
                      onChanged: (value) =>
                          values[i] = hidden.contains(i) ? value : value.trim(),
                    ),
                  ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: submit,
                  child: Text(action ?? t('Continuar', 'Continue')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> confirmTransfer(String provider, {String? account}) async {
    if (!mounted) return false;
    final ok = await menu(
      provider,
      [('yes', Icons.sync, t('Confirmar e sincronizar', 'Confirm and sync'))],
      description: [
        if (account != null && account.isNotEmpty)
          account
        else
          t(
            'Confira a conta escolhida no serviço.',
            'Check the account you selected with the provider.',
          ),
        t(
          'A sincronização inclui toda a biblioteca, os itens arquivados e as exclusões.',
          'Sync includes your entire library, archived items and deletions.',
        ),
      ].join('\n'),
    );
    return mounted && ok == 'yes';
  }

  Future<CloudFiles?> connectCloud(
    String service, {
    bool silent = false,
    bool custom = false,
  }) async {
    if (service == mega) {
      if (megaSession) {
        if (!silent && !await confirmTransfer(service)) return null;
        return MegaCloud({});
      }
      if (silent) throw const CloudFailure('auth');
      final login = await cloudFields(
        mega,
        t(
          'O cliente MEGA usa sua conta para sincronizar a pasta Folio-v1. A senha não é salva. Ao fechar o app, a sessão local termina.',
          'The MEGA client uses your account to sync the Folio-v1 folder. Your password is never saved. Closing the app ends the local session.',
        ),
        [
          t('E-mail', 'Email'),
          t('Senha', 'Password'),
          t('Código 2FA, se ativado', '2FA code, if enabled'),
        ],
        hidden: {1},
        optional: 2,
        action: t('Continuar', 'Continue'),
      );
      if (login == null) return null;
      if (!await confirmTransfer(service, account: login[0])) return null;
      return MegaCloud({
        'Email': login[0],
        'Password': login[1],
        'OTP': login[2],
      });
    }
    if (service == drive && Platform.isAndroid) {
      final token = await googleAndroid(silent: silent);
      if (!silent && !await confirmTransfer(service)) return null;
      return RestCloud(drive, token);
    }
    final saved = custom ? null : await grants.read(service);
    if (!mounted) return null;
    if (saved != null) {
      try {
        final client = OAuth(service, saved['id'], secret: saved['secret']);
        final tokens = await client.refresh(saved['refresh']);
        final result = await _finishAuth(
          client,
          tokens,
          previous: saved['refresh'],
        );
        if (!silent &&
            !await confirmTransfer(service, account: saved['account']))
          return null;
        return result;
      } on CloudFailure catch (e) {
        if (silent || e.code != 'auth' && e.code != 'client') rethrow;
        if (!mounted) return null;
      }
    }

    if (silent) throw const CloudFailure('auth');
    String id = custom
        ? ''
        : saved?['id'] ??
              switch (service) {
                dropbox => const String.fromEnvironment('DROPBOX_APP_KEY'),
                oneDrive => const String.fromEnvironment('ONEDRIVE_CLIENT_ID'),
                drive => const String.fromEnvironment(
                  'GOOGLE_DESKTOP_CLIENT_ID',
                ),
                _ => '',
              };
    String? secret =
        saved?['secret'] ??
        const String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_SECRET');
    if (service != drive) secret = null;
    if (service == drive && secret!.isEmpty) id = '';
    if (id.isEmpty) {
      final info = switch (service) {
        dropbox => t(
          'Para a primeira conexão, informe a chave do app cadastrado no Dropbox com acesso à pasta do aplicativo. Use a mesma chave nos seus aparelhos.',
          'For the first connection, enter the App key registered with Dropbox for App folder access. Use the same key on your devices.',
        ),
        oneDrive => t(
          'Informe o ID do aplicativo registrado no Microsoft Entra com fluxo de cliente público e permissão Files.ReadWrite.AppFolder.',
          'Enter the application ID registered in Microsoft Entra with public client flows and Files.ReadWrite.AppFolder permission.',
        ),
        _ => t(
          'Use as credenciais OAuth de aplicativo para computador no Google Cloud. Ative a API Drive e use o mesmo projeto no Android.',
          'Use Desktop app OAuth credentials from Google Cloud. Enable the Drive API and use the same project on Android.',
        ),
      };
      final fields = await cloudFields(service, info, [
        service == dropbox ? 'App key' : 'Client ID',
        if (service == drive) 'Client secret',
      ], hidden: service == drive ? {1} : {});
      if (fields == null || !mounted) return null;
      id = fields.first;
      if (service == drive) secret = fields.last.trim();
    }
    final client = OAuth(service, id, secret: secret);
    const dropPort = int.fromEnvironment('DROPBOX_LOOPBACK_PORT');
    const microsoftRedirect = bool.fromEnvironment('ONEDRIVE_LOOPBACK');
    if (Platform.isLinux &&
        !custom &&
        saved == null &&
        (service == dropbox && dropPort > 0 ||
            service == oneDrive && microsoftRedirect)) {
      final stop = Completer<void>();
      cancelLogin = stop;
      refresh();
      try {
        final result = await client.desktopLogin(
          stop.future,
          port: service == dropbox ? dropPort : 0,
        );
        if (result == null) return null;
        return await _finishAuth(client, result);
      } on SocketException {
        // Keep the manual flow if the registered port is unavailable.
      } finally {
        cancelLogin = null;
        refresh();
      }
    }
    late final Entry? tokens;
    if (service == dropbox) {
      await launchLogin(client.loginUrl());
      if (!mounted) return null;
      final code = await cloudFields(
        dropbox,
        t(
          'Autorize no navegador e cole o código de uso único exibido pelo Dropbox.',
          'Approve in the browser and paste the one-time code shown by Dropbox.',
        ),
        [t('Código de autorização', 'Authorization code')],
        hidden: {0},
        action: t('Sincronizar', 'Sync'),
      );
      if (code == null) return null;
      tokens = await client.code(code.first.trim());
    } else if (service == oneDrive) {
      final challenge = await client.microsoftCode();
      final url = Uri.parse(challenge['verification_uri']);
      final interval = (challenge['interval'] as int?) ?? 5;
      final until = DateTime.now().add(
        Duration(seconds: challenge['expires_in']),
      );
      final open = await menu(oneDrive, [
        (
          'open',
          Icons.open_in_browser,
          t('Copiar código e abrir Microsoft', 'Copy code and open Microsoft'),
        ),
      ], description: challenge['user_code'] + '\n' + url.toString());
      if (open == null || !mounted) return null;
      await Clipboard.setData(ClipboardData(text: challenge['user_code']));
      await launchLogin(url);
      final stop = Completer<void>();
      cancelLogin = stop;
      refresh();
      var seconds = interval.clamp(1, 60);
      try {
        while (mounted && !stop.isCompleted && DateTime.now().isBefore(until)) {
          await Future.any([
            stop.future,
            Future<void>.delayed(Duration(seconds: seconds)),
          ]);
          if (!mounted || stop.isCompleted) return null;
          try {
            final grant = await client.microsoftFinish(
              challenge['device_code'],
            );
            if (!mounted || stop.isCompleted) return null;
            return await _finishAuth(client, grant);
          } on CloudFailure catch (e) {
            if (e.code == 'slow') {
              seconds += 5;
            } else if (e.code != 'pending') {
              rethrow;
            }
          }
        }
        if (stop.isCompleted) return null;
        throw const CloudFailure('auth');
      } finally {
        cancelLogin = null;
        refresh();
      }
    } else {
      final cancel = Completer<void>();
      cancelLogin = cancel;
      refresh();
      try {
        tokens = await client.desktopLogin(cancel.future);
      } finally {
        cancelLogin = null;
        refresh();
      }
    }
    return tokens == null ? null : _finishAuth(client, tokens);
  }

  Future<CloudFiles?> _finishAuth(
    OAuth client,
    Entry tokens, {
    String? previous,
  }) async {
    final access = tokens['access_token'];
    if (access is! String || access.isEmpty) throw const CloudFailure('auth');
    final account = tokens['account_id'] is String
        ? tokens['account_id'] as String
        : null;
    if (previous == null &&
        !await confirmTransfer(client.provider, account: account))
      return null;
    final fresh = tokens['refresh_token'];
    final refresh = fresh is String && fresh.isNotEmpty ? fresh : previous;
    if (refresh != null && previous != refresh) {
      final stored = await grants.save(client.provider, {
        'id': client.clientId,
        'refresh': refresh,
        if (account != null) 'account': account,
        if (client.secret != null) 'secret': client.secret,
      });
      if (!stored)
        message(
          t(
            'Chaveiro indisponível. A conexão será mantida apenas nesta sessão.',
            'Credential storage unavailable. Connection will last for this session only.',
          ),
        );
    }
    return RestCloud(client.provider, access);
  }

  String cloudError(Object error) {
    final code = error is CloudFailure ? error.code : 'network';
    return switch (code) {
      'destination' => t(
        'A cópia deste aparelho não foi encontrada. Confira a conta e selecione o serviço para confirmar o destino.',
        'This device’s copy is missing. Check your account and select the provider again to confirm the destination.',
      ),
      'auth' => t(
        'A autorização expirou ou foi recusada. Conecte a conta novamente.',
        'Authorization expired or was denied. Reconnect your account.',
      ),
      'client' => t(
        'Confira o cadastro e as credenciais do aplicativo.',
        'Check the application registration and credentials.',
      ),
      'google' => t(
        'Autorização não concluída. Confira o Google Play Services e o cadastro OAuth de org.folio.writer e seu certificado no Google Cloud.',
        'Authorization incomplete. Check Google Play services and the OAuth registration of org.folio.writer and its certificate in Google Cloud.',
      ),
      'mfa' => t(
        'O MEGA exige o código de dois fatores.',
        'MEGA requires a two-factor code.',
      ),
      'permission' => t(
        'Verifique as permissões do aplicativo e o acesso à conta.',
        'Check application permissions and account access.',
      ),
      'invalid' => t(
        'Cópia inválida. Verifique os arquivos do Fólio na nuvem.',
        'Invalid snapshot. Check your Fólio cloud files.',
      ),
      'incomplete' => t(
        'O serviço devolveu uma lista incompleta. Nenhuma cópia foi enviada. Tente novamente.',
        'The service returned a partial file list. Nothing was uploaded. Try again.',
      ),
      'size' => t(
        'A biblioteca excede o limite de sincronização.',
        'Library exceeds the sync limit.',
      ),
      'conflict' => t(
        'Conflito na nuvem. Confira a pasta e sincronize novamente.',
        'Cloud conflict. Check the folder and sync again.',
      ),
      'rate' => t(
        'Muitas solicitações. Tente novamente mais tarde.',
        'Too many requests. Try again later.',
      ),
      'quota' => t('Sem espaço na nuvem.', 'Cloud storage is full.'),
      'browser' => t(
        'Não foi possível abrir o navegador de autorização.',
        'Could not open the authorization browser.',
      ),
      'storage' => t(
        'Não foi possível atualizar o chaveiro.',
        'Could not update credential storage.',
      ),
      _ => t(
        'Sincronização não concluída. Confira a conexão e tente novamente.',
        'Sync incomplete. Check your connection and try again.',
      ),
    };
  }
}

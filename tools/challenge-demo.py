"""Second-player API client for a one-phone Challenge demo. No admin key needed.

join CODE joins the phone-created room. finish submits the bundled canonical
solution through the real Edge verifier. status reads the server outcome.
Private guest credentials and fixed submission IDs stay in ignored .toolchains/.
"""
import argparse
import json
from pathlib import Path
import re
import sys
import urllib.error
import urllib.request
import uuid

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['join', 'finish', 'status'])
    parser.add_argument('code', nargs='?')
    args = parser.parse_args()
    config = json.loads((ROOT / 'app/config/supabase.hosted.json').read_text())
    base = config['SUPABASE_URL'].rstrip('/')
    if not re.fullmatch(r'https://[a-z]{20}\.supabase\.co', base):
        parser.error('Expected the configured hosted HTTPS backend.')
    path = ROOT / '.toolchains/supabase/demo-opponent.json'
    state = json.loads(path.read_text()) if path.exists() else {'rooms': {}}
    if state.get('url', base) != base:
        parser.error('Saved guest belongs to another backend; use its original configuration.')
    state['url'] = base

    def save():
        path.parent.mkdir(parents=True, exist_ok=True)
        # Credentials are never printed or included in evidence.
        path.touch(mode=0o600, exist_ok=True)
        path.chmod(0o600)
        path.write_text(json.dumps(state, indent=2) + '\n')

    def call(endpoint, payload, authenticated=True):
        def send():
            headers = {'Content-Type': 'application/json', 'apikey': config['SUPABASE_PUBLISHABLE_KEY']}
            if authenticated:
                headers['Authorization'] = 'Bearer ' + state['access_token']
            request = urllib.request.Request(base + endpoint, data=json.dumps(payload).encode(), headers=headers)
            with urllib.request.urlopen(request, timeout=15) as result:
                return json.load(result)
        try:
            return send()
        except urllib.error.HTTPError as error:
            if error.code == 401 and authenticated and state.get('refresh_token'):
                renewed = call('/auth/v1/token?grant_type=refresh_token', {'refresh_token': state['refresh_token']}, authenticated=False)
                state.update({key: renewed[key] for key in ['access_token', 'refresh_token']})
                save()
                return send()
            body = json.loads(error.read())
            raise RuntimeError(f"HTTP {error.code}: {body.get('message', body.get('msg', 'Request failed'))}") from None

    if args.action == 'join':
        code = (args.code or input('Phone invite code: ')).strip().upper()
        if not re.fullmatch('[A-Z0-9]{8}', code):
            parser.error('Enter the eight-character code shown on the phone.')
        if 'access_token' not in state:
            guest = call('/auth/v1/signup', {}, authenticated=False)
            state.update({key: guest[key] for key in ['access_token', 'refresh_token']})
            state['owner'] = guest['user']['id']
            save()
        if code in state['rooms']:
            room_id = state['rooms'][code]['room_id']
            room = call('/rest/v1/rpc/get_challenge_status', {'p_room_id': room_id})
        else:
            room = call('/rest/v1/rpc/join_challenge', {'p_invite_code': code})
            state['rooms'][code] = {'room_id': room['room_id'], 'submission_id': str(uuid.uuid4())}
        state['current_code'] = code
        save()
    else:
        code = state.get('current_code')
        if not code:
            parser.error('Run join with the phone invite code first.')
        saved = state['rooms'][code]
        room = call('/rest/v1/rpc/get_challenge_status', {'p_room_id': saved['room_id']})
        if args.action == 'finish':
            if 'payload' not in saved:
                level = next((level for level in json.loads((ROOT / 'app/assets/data/levels.json').read_text())['levels']
                              if level['id'] == room['level_id'] and level['version'] == room['level_version']), None)
                if level is None:
                    raise RuntimeError('The room map/version is not bundled; no solution submitted.')
                saved['payload'] = {'room_id': saved['room_id'], 'submission_id': saved['submission_id'],
                                    'actions': [{'type': 'move', 'direction': direction} for direction in level['solution']]}
                save()  # Retry always uses this exact payload and UUID.
            result = call('/functions/v1/submit-challenge', saved['payload'])
            print(f"API opponent: {result['status']}; server-verified steps: {result['verified_steps']}")
            room = call('/rest/v1/rpc/get_challenge_status', {'p_room_id': saved['room_id']})
    own = next((p for p in room['participants'] if p.get('role') == 'self'), {})
    print(json.dumps({'client': 'Laptop API opponent (not a second Android device)', 'level': room['level_id'],
                      'room_status': room['status'], 'outcome': room['outcome'],
                      'opponent_verified_steps': own.get('verified_steps')}, indent=2))
    print('On the phone: Refresh the room/result to see the latest server state.')


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, KeyError, RuntimeError) as error:
        print(f'Demo request failed: {error}', file=sys.stderr)
        print('Do not clear the private state; retry with the same saved ID/payload.', file=sys.stderr)
        raise SystemExit(1)

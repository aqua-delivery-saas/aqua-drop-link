"""Read-only API regressions. Run with the project's VITE_SUPABASE_* environment."""
import json
import os
import unittest
from urllib.error import HTTPError
from urllib.request import Request, urlopen


class PublicAvailabilityTests(unittest.TestCase):
    def request(self, path, payload=None):
        key = os.environ['VITE_SUPABASE_PUBLISHABLE_KEY']
        request = Request(
            os.environ['VITE_SUPABASE_URL'] + '/rest/v1/' + path,
            data=json.dumps(payload).encode() if payload is not None else None,
            headers={'apikey': key, 'Authorization': 'Bearer ' + key,
                     'Content-Type': 'application/json'},
        )
        try:
            with urlopen(request, timeout=20) as response:
                return response.status, json.load(response)
        except HTTPError as error:
            return error.code, None

    def test_anonymous_users_cannot_read_subscription_records(self):
        status, _ = self.request('subscriptions?select=id&limit=1')
        self.assertIn(status, (401, 403))

    def test_public_availability_requires_city_or_slug(self):
        status, data = self.request('rpc/get_orderable_distributor_ids', {})
        self.assertEqual(status, 200)
        self.assertEqual(data, [])

    def test_unknown_distributor_is_not_orderable(self):
        status, data = self.request('rpc/get_orderable_distributor_ids',
                                    {'p_slug': 'security-test-nonexistent-distributor'})
        self.assertEqual(status, 200)
        self.assertEqual(data, [])


if __name__ == '__main__':
    unittest.main()
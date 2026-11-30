import os
import unittest

from fonitas import FonitasClient, FonitasError, Status, Tier

LIB = os.environ.get(
    "FONITAS_CORE_LIB",
    os.path.abspath(
        os.path.join(
            os.path.dirname(__file__),
            "..",
            "..",
            "..",
            "fonitas-license-core",
            "target",
            "debug",
            "libfonitas_core.dylib",
        )
    ),
)


class ClientTests(unittest.TestCase):
    def test_status_message(self):
        err = FonitasError(Status.EXPIRED)
        self.assertEqual(str(err), "fonitas: lease expired")
        self.assertEqual(Tier.from_code(99), Tier.NONE)

    def test_client_fail_closed_without_a_lease(self):
        client = FonitasClient(LIB)
        self.assertFalse(client.is_valid())
        self.assertFalse(client.has_feature("ssh_sync"))
        self.assertEqual(client.get_tier(), Tier.NONE)

        with self.assertRaises(FonitasError) as empty:
            client.init("", "")
        self.assertEqual(empty.exception.status, Status.INVALID_ARG)

        client.init("fonitas_sdk_python_test", "")
        self.assertFalse(client.is_valid())
        self.assertEqual(client.get_tier(), Tier.NONE)
        self.assertFalse(client.has_feature("pro_export"))

        with self.assertRaises(FonitasError) as code:
            client.activate("")
        self.assertEqual(code.exception.status, Status.INVALID_ARG)
        client.deactivate()


if __name__ == "__main__":
    unittest.main()

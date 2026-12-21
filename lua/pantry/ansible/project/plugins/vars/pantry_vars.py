from ansible.plugins.vars.host_group_vars import VarsModule as HostGroupVars

DOCUMENTATION = """
    name: pantry_vars
    short_description: Loads group_vars and host_vars, without the files encrypted with Ansible Vault
    description:
      - Works as host_group_vars, and skips each file that starts with the Ansible Vault header.
      - The pantry.nvim ansible jar uses it when it asks Ansible about a project, so that Ansible decrypts nothing.
    options:
      stage:
        ini:
          - key: stage
            section: vars_pantry_vars
        env:
          - name: ANSIBLE_VARS_PLUGIN_STAGE
    extends_documentation_fragment:
      - vars_plugin_staging
"""


def _encrypted(path):
    try:
        with open(path, "rb") as handle:
            return handle.read(14) == b"$ANSIBLE_VAULT"
    except OSError:
        return False


class VarsModule(HostGroupVars):
    def load_found_files(self, loader, data, found_files):
        plain = [found for found in found_files if not _encrypted(found)]
        return super().load_found_files(loader, data, plain)

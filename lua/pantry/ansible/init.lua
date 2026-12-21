return require("pantry.ansible.jar").new({
  require("pantry.ansible.trust"),
  require("pantry.ansible.run"),
  require("pantry.ansible.vault"),
  require("pantry.ansible.results"),
  require("pantry.ansible.project"),
})

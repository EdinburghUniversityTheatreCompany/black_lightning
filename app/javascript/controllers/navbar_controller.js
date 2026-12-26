import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["menu", "toggler"]

  connect() {
    this.handleOutsideClick = (event) => {
      if (!this.element.contains(event.target)) {
        this.closeDropdowns()
      }
    }
    this.handleKeydown = (event) => {
      if (event.key === "Escape") {
        this.closeDropdowns()
      }
    }
    document.addEventListener("click", this.handleOutsideClick)
    document.addEventListener("keydown", this.handleKeydown)
  }

  disconnect() {
    document.removeEventListener("click", this.handleOutsideClick)
    document.removeEventListener("keydown", this.handleKeydown)
  }

  toggle() {
    const expanded = this.menuTarget.classList.toggle("show")
    this.togglerTarget.setAttribute("aria-expanded", String(expanded))
    if (!expanded) {
      this.closeDropdowns()
    }
  }

  toggleDropdown(event) {
    const button = event.currentTarget
    const item = button.closest(".nav-item.dropdown")
    if (!item) return

    const wasOpen = item.classList.contains("show")
    this.closeDropdowns()

    if (!wasOpen) {
      item.classList.add("show")
      button.setAttribute("aria-expanded", "true")
    }
  }

  closeDropdowns() {
    this.element.querySelectorAll(".nav-item.dropdown.show").forEach((item) => {
      item.classList.remove("show")
      const toggle = item.querySelector(".dropdown-toggle")
      if (toggle) {
        toggle.setAttribute("aria-expanded", "false")
      }
    })
  }
}

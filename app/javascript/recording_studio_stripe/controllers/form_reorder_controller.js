import { Controller } from "@hotwired/stimulus"

// Card line reorder moves hidden order fields without firing input or change.
// FlatPack unsaved-changes compares the form on those events, so this asks it to look again.
export default class extends Controller {
  connect() {
    this.notifyForm = this.notifyForm.bind(this)
    this.element.addEventListener("list:reordered", this.notifyForm)
  }

  disconnect() {
    this.element.removeEventListener("list:reordered", this.notifyForm)
  }

  notifyForm() {
    this.element.dispatchEvent(new Event("change", { bubbles: true }))
  }
}

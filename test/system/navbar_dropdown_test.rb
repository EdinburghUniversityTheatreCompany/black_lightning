require "application_system_test_case"

class NavbarDropdownTest < ApplicationSystemTestCase
  test "mobile navbar dropdowns toggle closed when clicked again" do
    resize_window_to(390, 844)
    visit root_path

    find(".navbar-toggler").click
    assert_selector ".navbar-collapse.show"

    toggles = all(".nav-item.dropdown > button.dropdown-toggle")
    assert_operator toggles.size, :>=, 2, "Expected at least two navbar dropdowns"

    first_toggle = toggles[0]
    first_item = first_toggle.find(:xpath, "..")

    first_toggle.click
    assert_equal "true", first_toggle["aria-expanded"]
    assert first_item.has_css?(".dropdown-menu", visible: :visible)

    first_toggle.click
    assert_equal "false", first_toggle["aria-expanded"]
    assert first_item.has_no_css?(".dropdown-menu", visible: :visible)

    # Opening a second dropdown closes the first one.
    second_toggle = toggles[1]
    second_item = second_toggle.find(:xpath, "..")

    first_toggle.click
    assert first_item.has_css?(".dropdown-menu", visible: :visible)

    second_toggle.click
    assert first_item.has_no_css?(".dropdown-menu", visible: :visible)
    assert second_item.has_css?(".dropdown-menu", visible: :visible)
  ensure
    restore_window_size
  end
end

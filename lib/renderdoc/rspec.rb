# frozen_string_literal: true

require "rspec/core"

require_relative "../renderdoc"
require_relative "rspec_integration"

RenderDoc::RSpecIntegration.install!

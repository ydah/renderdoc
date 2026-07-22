#!/usr/bin/env ruby
# frozen_string_literal: true

# Usage: ruby script/generate_native_api.rb path/to/renderdoc_app.h [output]
#
# The committed binding was generated from:
# https://raw.githubusercontent.com/baldurk/renderdoc/v1.25/renderdoc/api/app/renderdoc_app.h

HEADER_PATH = ARGV.fetch(0) do
  warn "usage: #{$PROGRAM_NAME} path/to/renderdoc_app.h [output]"
  exit 1
end
OUTPUT_PATH = ARGV[1]

TYPE_MAP = {
  "float" => ":float",
  "int" => ":int",
  "uint32_t" => ":uint32",
  "uint64_t" => ":uint64",
  "void" => ":void"
}.freeze

def without_comments(source)
  source.gsub(%r{/\*.*?\*/}m, "").gsub(%r{//[^\n]*}, "")
end

def ffi_type(c_type, return_type: false)
  normalized = c_type.gsub(/\s+/, " ").strip
  return ":pointer" if normalized.include?("*") && (return_type || !normalized.start_with?("const char"))
  return ":string" if normalized.start_with?("const char")
  return ":pointer" if normalized.match?(/RENDERDOC_(DevicePointer|WindowHandle)/)
  return ":int" if normalized.match?(/RENDERDOC_(CaptureOption|InputButton|Version)/)

  base_type = normalized.sub(/\s+[a-zA-Z_]\w*\z/, "")
  TYPE_MAP.fetch(base_type) { raise "unsupported C type: #{c_type.inspect}" }
end

def parse_signatures(header)
  typedef_pattern = /typedef\s+([^;{}]+?)\(RENDERDOC_CC\s+\*pRENDERDOC_(\w+)\)\s*\((.*?)\)\s*;/m

  without_comments(header).scan(typedef_pattern).to_h do |return_type, name, arguments|
    argument_types = arguments.strip
    argument_types = argument_types.split(",").map { |argument| ffi_type(argument) } unless argument_types.empty? || argument_types == "void"
    argument_types = [] unless argument_types.is_a?(Array)
    [name, [ffi_type(return_type, return_type: true), argument_types]]
  end
end

def parse_table_fields(header)
  body = header.match(/typedef struct RENDERDOC_API_1_6_0\s*\{(.*?)\}\s*RENDERDOC_API_1_6_0\s*;/m)&.captures&.first
  raise "RENDERDOC_API_1_6_0 was not found" unless body

  body = without_comments(body).gsub(/union\s*\{(.*?)\}\s*;/m) do
    Regexp.last_match(1).scan(/(pRENDERDOC_\w+)\s+(\w+)\s*;/).last.join(" ") + ";"
  end
  body.scan(/pRENDERDOC_\w+\s+(\w+)\s*;/).flatten
end

def parse_enum(header, name)
  body = without_comments(header).match(/typedef enum #{name}\s*\{(.*?)\}\s*#{name}\s*;/m)&.captures&.first
  raise "#{name} was not found" unless body

  values = {}
  current_value = -1
  body.split(",").each do |entry|
    next if entry.strip.empty?

    constant, expression = entry.strip.split("=", 2).map(&:strip)
    current_value = if expression
                      values.fetch(expression) { Integer(expression, 0) }
                    else
                      current_value + 1
                    end
    values[constant] = current_value
  end
  values
end

def snake_case(name)
  name.gsub(/([a-z\d])([A-Z])/, "\\1_\\2").downcase
end

def option_name(constant)
  snake_case(constant.delete_prefix("eRENDERDOC_Option_"))
    .gsub("v_sync", "vsync")
    .gsub("apivalidation", "api_validation")
end

def key_name(constant)
  name = snake_case(constant.delete_prefix("eRENDERDOC_Key_"))
  {"page_dn" => "page_down", "prt_scrn" => "print_screen"}.fetch(name, name)
end

def format_symbol_array(values, indent: 6)
  padding = " " * indent
  values.map { |value| "#{padding}#{value}" }.join("\n")
end

def format_hash(values, key_transform, reject: [])
  entries = values.filter_map do |constant, value|
    next if reject.include?(constant)

    "      #{key_transform.call(constant).to_sym.inspect} => #{value}"
  end
  entries.join(",\n")
end

header = File.read(HEADER_PATH)
fields = parse_table_fields(header)
signatures = parse_signatures(header)
missing_signatures = fields.reject { |field| signatures.key?(field) }
raise "missing signatures: #{missing_signatures.join(', ')}" unless missing_signatures.empty?

options = parse_enum(header, "RENDERDOC_CaptureOption")
keys = parse_enum(header, "RENDERDOC_InputButton")

function_signatures = fields.map do |field|
  return_type, argument_types = signatures.fetch(field)
  arguments = argument_types.empty? ? "[]" : "%i[#{argument_types.map { |type| type.delete_prefix(':') }.join(' ')}]"
  "      #{field}: [#{return_type}, #{arguments}]"
end.join(",\n")

generated = <<~RUBY
  # frozen_string_literal: true

  # Generated from RenderDoc's renderdoc_app.h by script/generate_native_api.rb.
  # Source: RenderDoc v1.25, RENDERDOC_API_1_6_0. Do not edit by hand.
  module RenderDoc
    module Native
      API_VERSION = 10_600

      API_TABLE_FIELDS = %i[
  #{format_symbol_array(fields)}
      ].freeze

      FUNCTION_SIGNATURES = {
  #{function_signatures}
      }.freeze

      CAPTURE_OPTIONS = {
  #{format_hash(options, method(:option_name))}
      }.freeze

      INPUT_BUTTONS = {
  #{format_hash(keys, method(:key_name), reject: %w[eRENDERDOC_Key_NonPrintable eRENDERDOC_Key_Max])}
      }.freeze
    end
  end
RUBY

if OUTPUT_PATH
  File.write(OUTPUT_PATH, generated)
else
  puts generated
end

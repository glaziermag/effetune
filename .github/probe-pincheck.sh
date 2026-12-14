ruby -e '
  unpinned = []
  Dir[".github/workflows/*.{yml,yaml}"].sort.each do |path|
    File.readlines(path).each_with_index do |line, index|
      next unless line =~ /uses:\s+(\S+)/
      reference = $1
      next if reference.start_with?("./")
      next if reference =~ /@\h{40}\z/
      unpinned << "#{path}:#{index + 1} #{reference}"
    end
  end
  unless unpinned.empty?
    abort("Workflow actions must be pinned to a commit SHA:\n#{unpinned.join("\n")}")
  end
  puts "All external workflow actions are pinned to a commit SHA."
'

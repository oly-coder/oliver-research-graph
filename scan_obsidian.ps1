param(
    [string]$VaultDir = "C:\Users\Oliver\Downloads\_AI\Wordpress",
    [string]$OutDir = "C:\Users\Oliver\Downloads\_AI\Olygrok\oliver-research-graph\data"
)

# 4-pillar unified multilingual concepts (VN + EN + FR merged into 1 node)
$concepts = @(
    # 1. Architecture & Urbanism
    @{ id='architecture'; label='Architecture'; domain='Architecture & Urbanism'; terms=@('architecture','architectural','architecte','kiến trúc','kiến-trúc') },
    @{ id='urbanism'; label='Urbanism'; domain='Architecture & Urbanism'; terms=@('urbanism','urbanisme','urbaniste','đô thị','đô-thị','quy hoạch','quy-hoạch') },
    @{ id='wayfinding-3d-maps'; label='Wayfinding & 3D Maps'; domain='Architecture & Urbanism'; terms=@('wayfinding','3dwayfinder','3d maps','3d map','bản đồ','bản-đồ','cartographie','navigation intérieure') },
    @{ id='3d-modeling-rhino'; label='3D Modeling & Rhino'; domain='Architecture & Urbanism'; terms=@('rhino','rhino 8','3d modeling','modélisation 3d','blender','three.js') },
    @{ id='ensa-sorbonne'; label='ENSA & Sorbonne'; domain='Architecture & Urbanism'; terms=@('ensa','paris-la villette','la villette','campus france','sorbonne','dufl','dulf') },
    @{ id='design-drawing'; label='Design Drawing'; domain='Architecture & Urbanism'; terms=@('design drawing','francis ching','architectural imagination','ornamental metalwork') },

    # 2. History, Society & Journalism
    @{ id='history-colonial'; label='History & Colonial Saigon'; domain='History, Society & Journalism'; terms=@('history','histoire','lịch sử','lịch-sử','colonial','colonie','franchini','di sản','heritage','patrimoine') },
    @{ id='society-politics'; label='Society & Politics'; domain='History, Society & Journalism'; terms=@('société','xã hội','xã-hội','politique','chính trị','chính-trị') },
    @{ id='journalism-writing'; label='Journalism & Writing'; domain='History, Society & Journalism'; terms=@('journalisme','journalism','journaliste','ký giả','báo chí','écriture') },
    @{ id='literature-sartre'; label='Literature & Sartre'; domain='History, Society & Journalism'; terms=@('sartre','la nausée','littérature','văn học','philosophie','triết học') },

    # 3. Design & Visual
    @{ id='design'; label='Design'; domain='Design & Visual'; terms=@('design','thiết kế','thiết-kế') },
    @{ id='event-spatial-design'; label='Event & Spatial Design'; domain='Design & Visual'; terms=@('booth design','stage design','event graphics','photobooth','experience design','conference','forum','exhibition','triển lãm') },
    @{ id='branding-print'; label='Branding & Print'; domain='Design & Visual'; terms=@('branding','key visual','merchandise','magazine','editorial','print','in ấn','typography','lasalle') },
    @{ id='videography-photography'; label='Videography & Photography'; domain='Design & Visual'; terms=@('videography','davinci','davinci resolve','explainer video','youtube','video','photographie','photography','nhiếp ảnh') },

    # 4. French & AI Tools
    @{ id='french-language'; label='Français'; domain='French & AI Tools'; terms=@('français','tiếng pháp','tiếng-pháp','french','fle') },
    @{ id='dalf-delf-tcf'; label='DALF / DELF / TCF'; domain='French & AI Tools'; terms=@('dalf','delf','tcf','b1','b2','c1','c2') },
    @{ id='grammar-style'; label='Grammar & Style'; domain='French & AI Tools'; terms=@('grammaire','ngữ pháp','connecteurs','passé simple','conditionnel','voix passive','expression et style','bescherelle','rédaction') },
    @{ id='ai-automation'; label='AI & Automation'; domain='French & AI Tools'; terms=@('artificial intelligence','intelligence artificielle','trí tuệ nhân tạo','virtual assistant','orchestration','agent','grok','olygrok','muse','olymuse','muse code','gemini','olygemini','kling','kling.ai'); caseTerms=@('AI') },
    @{ id='cursor-web'; label='Cursor & Web'; domain='French & AI Tools'; terms=@('cursor','wordpress','github','python','javascript','html','csv') }
)

$files = Get-ChildItem -Path $VaultDir -Filter *.md -Recurse -File | Where-Object {
    $_.Name -notmatch '^(brief_|edit_|CONTINUATION)' -and
    ($_.FullName -notmatch '\\(\.obsidian|\.trash|\.git|node_modules)\\')
}

$compiled = @{}
foreach ($c in $concepts) {
    $escaped = ($c.terms | Sort-Object { -$_.Length } | ForEach-Object { [regex]::Escape($_) }) -join '|'
    $compiled[$c.id] = New-Object System.Text.RegularExpressions.Regex("(?i)(?<!\w)($escaped)(?!\w)")
    if ($c.caseTerms) {
        $ce = ($c.caseTerms | ForEach-Object { [regex]::Escape($_) }) -join '|'
        $compiled[$c.id + '_cs'] = New-Object System.Text.RegularExpressions.Regex("(?<!\w)($ce)(?!\w)")
    }
}

$mentions = @{}
$notesMap = @{}
$coOccur = @{}
foreach ($c in $concepts) {
    $mentions[$c.id] = 0
    $notesMap[$c.id] = New-Object System.Collections.Generic.List[string]
}

foreach ($f in $files) {
    $raw = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    $title = $f.BaseName
    $body = $raw
    if ($raw.StartsWith('---')) {
        $endIdx = $raw.IndexOf("`n---", 3)
        if ($endIdx -gt 0) {
            $fm = $raw.Substring(3, $endIdx - 3)
            if ($fm -match '(?m)^title:\s*(.+)$') { $title = $Matches[1].Trim().Trim('"\''') }
            $body = $raw.Substring($endIdx + 4)
        }
    }
    $text = "$title `n $body"
    $text = [regex]::Replace($text, '```[\s\S]*?```', ' ')
    $text = [regex]::Replace($text, 'https?://\S+', ' ')
    $text = [regex]::Replace($text, '<[^>]+>', ' ')

    $present = New-Object System.Collections.Generic.List[string]
    foreach ($c in $concepts) {
        $cnt = $compiled[$c.id].Matches($text).Count
        if ($compiled.ContainsKey($c.id + '_cs')) { $cnt += $compiled[$c.id + '_cs'].Matches($text).Count }
        if ($cnt -gt 0) {
            $mentions[$c.id] += $cnt
            $notesMap[$c.id].Add($title)
            $present.Add($c.id)
        }
    }

    $sortedP = $present | Sort-Object
    for ($i = 0; $i -lt $sortedP.Count; $i++) {
        for ($j = $i + 1; $j -lt $sortedP.Count; $j++) {
            $key = "$($sortedP[$i])|||$($sortedP[$j])"
            if ($coOccur.ContainsKey($key)) { $coOccur[$key]++ } else { $coOccur[$key] = 1 }
        }
    }
}

$active = $concepts | Where-Object { $mentions[$_.id] -gt 0 } | Sort-Object { -$mentions[$_.id] }
$domById = @{}
foreach ($c in $active) { $domById[$c.id] = $c.domain }

if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$nodeLines = New-Object System.Collections.Generic.List[string]
$nodeLines.Add("id,label,domain,mentions,notes")
foreach ($c in $active) {
    $nList = ($notesMap[$c.id] | Select-Object -Unique | Select-Object -First 15) -join '|'
    $nList = $nList -replace '"', '""'
    $lbl = $c.label -replace '"', '""'
    $dom = $c.domain -replace '"', '""'
    $nodeLines.Add("`"$($c.id)`",`"$lbl`",`"$dom`",$($mentions[$c.id]),`"$nList`"")
}
[System.IO.File]::WriteAllLines("$OutDir\nodes.csv", $nodeLines, (New-Object System.Text.UTF8Encoding($false)))

$edges = @{}
foreach ($kv in $coOccur.GetEnumerator()) {
    $ab = $kv.Key -split '\|\|\|'
    $a = $ab[0]; $b = $ab[1]
    if (-not $domById.ContainsKey($a) -or -not $domById.ContainsKey($b)) { continue }
    $same = ($domById[$a] -eq $domById[$b])
    if (($same -and $kv.Value -ge 2) -or (-not $same -and $kv.Value -ge 8)) {
        $dom = if ($same) { $domById[$a] } else { 'Cross-domain' }
        $edges[$kv.Key] = @($dom, $kv.Value)
    }
}
$byDom = @{}
foreach ($c in $active) {
    if (-not $byDom.ContainsKey($c.domain)) { $byDom[$c.domain] = New-Object System.Collections.Generic.List[string] }
    $byDom[$c.domain].Add($c.id)
}
foreach ($d in $byDom.Keys) {
    $kws = $byDom[$d] | Sort-Object { -$mentions[$_] }
    if ($kws.Count -gt 1) {
        $hub = $kws[0]
        for ($i = 1; $i -lt $kws.Count; $i++) {
            $pair = (@($hub, $kws[$i]) | Sort-Object) -join '|||'
            if (-not $edges.ContainsKey($pair)) { $edges[$pair] = @($d, 1) }
        }
    }
}

$edgeLines = New-Object System.Collections.Generic.List[string]
$edgeLines.Add("source,target,domain,weight")
foreach ($kv in $edges.GetEnumerator()) {
    $ab = $kv.Key -split '\|\|\|'
    $edgeLines.Add("`"$($ab[0])`",`"$($ab[1])`",`"$($kv.Value[0])`",$($kv.Value[1])")
}
[System.IO.File]::WriteAllLines("$OutDir\edges.csv", $edgeLines, (New-Object System.Text.UTF8Encoding($false)))

Write-Output "SCANNED=$($files.Count) | NODES=$($active.Count) | EDGES=$($edges.Count)"
foreach ($c in $active) {
    Write-Output ("{0,-28} | {1,-30} | {2,4} mentions | {3,2} articles" -f $c.label, $c.domain, $mentions[$c.id], $notesMap[$c.id].Count)
}
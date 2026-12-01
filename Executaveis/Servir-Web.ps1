param([int]$Porta = 8000)

$ErrorActionPreference = 'Stop'
$pastaWeb = Join-Path $PSScriptRoot 'Web'
$tipos = @{
    '.html' = 'text/html; charset=utf-8'
    '.js' = 'application/javascript'
    '.wasm' = 'application/wasm'
    '.pck' = 'application/octet-stream'
    '.png' = 'image/png'
}

if (-not (Test-Path -LiteralPath (Join-Path $pastaWeb 'index.html') -PathType Leaf)) {
    throw 'Exporte o preset Web para Executaveis/Web antes de iniciar o servidor.'
}

$servidor = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $Porta)
$servidor.Start()
try {
    Write-Host "Abra http://127.0.0.1:$Porta no navegador. Use Ctrl+C para encerrar."
    while ($true) {
        $cliente = $servidor.AcceptTcpClient()
        try {
            $cliente.ReceiveTimeout = 3000
            $fluxo = $cliente.GetStream()
            $leitor = [System.IO.StreamReader]::new($fluxo)
            $pedido = $leitor.ReadLine()
            if ($pedido -notmatch '^GET /([A-Za-z0-9._-]*)(?:\?\S*)? HTTP/1\.[01]$') {
                continue
            }
            $nome = $Matches[1]
            if (-not $nome) { $nome = 'index.html' }
            while ($leitor.ReadLine()) {}

            $tipo = $tipos[[System.IO.Path]::GetExtension($nome)]
            $arquivo = Join-Path $pastaWeb $nome
            if ($tipo -and (Test-Path -LiteralPath $arquivo -PathType Leaf)) {
                $status = '200 OK'
                $corpo = [System.IO.File]::ReadAllBytes($arquivo)
            } else {
                $status = '404 Not Found'
                $tipo = 'text/plain'
                $corpo = [byte[]]@()
            }
            $cabecalho = [System.Text.Encoding]::ASCII.GetBytes(
                "HTTP/1.1 $status`r`nContent-Type: $tipo`r`nContent-Length: $($corpo.Length)`r`nConnection: close`r`n`r`n"
            )
            $fluxo.Write($cabecalho, 0, $cabecalho.Length)
            $fluxo.Write($corpo, 0, $corpo.Length)
        } catch [System.IO.IOException] {
            # O navegador pode cancelar uma requisição ao fechar ou recarregar a aba.
        } finally {
            $cliente.Dispose()
        }
    }
} finally {
    $servidor.Stop()
}

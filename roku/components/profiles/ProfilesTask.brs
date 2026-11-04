sub init()
    m.top.functionName = "runProfiles"
end sub
sub runProfiles()
    path = "/api/profiles"
    method = "GET"
    body = ""
    if m.top.action <> "list"
        method = "POST"
        if m.top.action = "update"
            method = "PUT"
            path += "/" + m.top.profileId.ToStr()
        end if
        body = FormatJson({name:m.top.profileName,avatar:m.top.avatar})
    end if
    port = CreateObject("roMessagePort")
    transfer = CreateObject("roUrlTransfer")
    transfer.SetMessagePort(port)
    transfer.SetUrl(m.top.baseUrl + path)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    transfer.AddHeader("X-Media-Client", "roku")
    transfer.AddHeader("Content-Type", "application/json")
    transfer.RetainBodyOnError(true)
    transfer.SetRequest(method)
    started = false
    if method = "GET" then started = transfer.AsyncGetToString() else started = transfer.AsyncPostFromString(body)
    if started
        event = Wait(12000, port)
        if Type(event) = "roUrlEvent"
            data = ParseJson(event.GetString())
            if event.GetResponseCode() >= 200 and event.GetResponseCode() < 300
                if method = "GET" and Type(data) = "roArray"
                    m.top.result = {profiles:data}
                    return
                else if method <> "GET" and Type(data) = "roAssociativeArray"
                    m.top.result = {saved:data}
                    return
                end if
            else if Type(data) = "roAssociativeArray"
                if GetInterface(data.detail,"ifString") <> invalid
                    m.top.result = {error:data.detail}
                    return
                end if
            end if
        end if
    end if
    transfer.AsyncCancel()
    m.top.result = {error:"Unable to load or save profiles. Check the server, then press OK to retry."}
end sub

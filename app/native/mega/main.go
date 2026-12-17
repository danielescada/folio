// MEGA client for explicit, foreground sync operations. No access to the
// filesystem, token store or other accounts. A session lives in RAM only.
package main

import "C"
import (
	"encoding/json"
	"errors"
	mega "github.com/t3rm1n4l/go-mega"
	"net/http"
	"regexp"
	"strings"
	"sync"
	"time"
)

const limit = 16 * 1024 * 1024
const directory = "Folio-v1"

var snapshot = regexp.MustCompile("^[0-9a-f]{32}\\.folio$")
var mu sync.Mutex
var current *mega.Mega
var parent *mega.Node
var nodes map[string]*mega.Node

type command struct {
	Op, Email, Password, OTP, Name, ID string
	Data                               []byte
}
type item struct {
	Name, ID string
	Size     int64
}
type reply struct {
	Error string
	Files []item
	Data  []byte
}

func clearSession() {
	current = nil
	parent = nil
	nodes = nil
}

func failure(err error) reply {
	if errors.Is(err, mega.EMFAREQUIRED) {
		return reply{Error: "mfa"}
	}
	if errors.Is(err, mega.ESID) || errors.Is(err, mega.EACCESS) || errors.Is(err, mega.ENOENT) {
		clearSession()
		return reply{Error: "auth"}
	}
	return reply{Error: "network"}
}

func run(q command) reply {
	switch q.Op {
	case "forget":
		clearSession()
		return reply{}
	case "list":
		m := mega.New().SetLogger(nil)
		m.SetAPIUrl(mega.API_URL)
		m.SetHTTPS(true)
		m.SetRetries(2)
		m.SetClient(&http.Client{Timeout: 35 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }})
		var err error
		if q.Email != "" && q.Password != "" {
			clearSession()
			err = m.MultiFactorLogin(strings.ToLower(q.Email), q.Password, q.OTP)
		} else if current != nil {
			err = m.LoginWithKeys(current.GetSessionID(), current.GetMasterKey())
		} else {
			return reply{Error: "auth"}
		}
		if err != nil {
			return failure(err)
		}
		current = m
		parent = nil
		nodes = make(map[string]*mega.Node)
		root := m.FS.GetRoot()
		if root == nil {
			return reply{Error: "invalid"}
		}
		dirs, err := m.FS.GetChildren(root)
		if err != nil {
			return failure(err)
		}
		for _, n := range dirs {
			if n.GetName() != directory {
				continue
			}
			if parent != nil || n.GetType() != mega.FOLDER {
				return reply{Error: "conflict"}
			}
			parent = n
		}
		result := reply{Files: []item{}}
		if parent == nil {
			return result
		}
		files, err := m.FS.GetChildren(parent)
		if err != nil {
			return failure(err)
		}
		for _, n := range files {
			if n.GetType() != mega.FILE || !snapshot.MatchString(n.GetName()) {
				continue
			}
			if len(result.Files) >= 128 || n.GetSize() > limit || n.GetSize() < 0 {
				return reply{Error: "size"}
			}
			nodes[n.GetHash()] = n
			result.Files = append(result.Files, item{n.GetName(), n.GetHash(), n.GetSize()})
		}
		return result
	case "read":
		n := nodes[q.ID]
		if current == nil || n == nil || n.GetSize() > limit {
			return reply{Error: "invalid"}
		}
		d, err := current.NewDownload(n)
		if err != nil {
			return failure(err)
		}
		var content []byte
		for i := 0; i < d.Chunks(); i++ {
			chunk, err := d.DownloadChunk(i)
			if err != nil {
				return failure(err)
			}
			if len(content)+len(chunk) > limit {
				return reply{Error: "invalid"}
			}
			content = append(content, chunk...)
		}
		if d.Finish() != nil || int64(len(content)) != n.GetSize() {
			return reply{Error: "invalid"}
		}
		return reply{Data: content}
	case "write":
		if current == nil || !snapshot.MatchString(q.Name) || len(q.Data) > limit || len(q.Data) == 0 {
			return reply{Error: "invalid"}
		}
		if parent == nil {
			dir, err := current.CreateDir(directory, current.FS.GetRoot())
			if err != nil {
				return failure(err)
			}
			parent = dir
		}
		u, err := current.NewUpload(parent, q.Name, int64(len(q.Data)))
		if err != nil {
			return failure(err)
		}
		for i := 0; i < u.Chunks(); i++ {
			p, n, e := u.ChunkLocation(i)
			if e != nil {
				return failure(e)
			}
			if e = u.UploadChunk(i, q.Data[p:p+int64(n)]); e != nil {
				return failure(e)
			}
		}
		created, err := u.Finish()
		if err != nil {
			return failure(err)
		}
		if created == nil || created.GetName() != q.Name || created.GetSize() != int64(len(q.Data)) {
			return reply{Error: "invalid"}
		}
		// Only retire this device's previous versions after MEGA confirms storage.
		for id, n := range nodes {
			if n.GetName() == q.Name && id != created.GetHash() {
				if e := current.Delete(n, false); e != nil {
					return failure(e)
				}
			}
		}
		return reply{}
	}
	return reply{Error: "invalid"}
}

//export folio_mega_call
func folio_mega_call(raw *C.char) (out *C.char) {
	mu.Lock()
	defer mu.Unlock()
	defer func() {
		if recover() != nil {
			clearSession()
			out = C.CString("{\"Error\":\"invalid\"}")
		}
	}()
	var q command
	if json.Unmarshal([]byte(C.GoString(raw)), &q) != nil {
		return C.CString("{\"Error\":\"invalid\"}")
	}
	bytes, _ := json.Marshal(run(q))
	return C.CString(string(bytes))
}

func main() {}
